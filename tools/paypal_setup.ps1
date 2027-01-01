# Creates the DoMark product, the two monthly plans and the webhook in PayPal.
#   tools/paypal_setup.ps1                 sandbox (default)
#   tools/paypal_setup.ps1 -Mode live      real money
# Reads PAYPAL_CLIENT_ID_<MODE> and PAYPAL_CLIENT_SECRET_<MODE> from the root .env and
# appends the new ids to it. Safe to run again: ids in .env are kept, and anything that
# already exists at PayPal is reused. No payment is made. Never prints secrets or tokens.
param(
    [ValidateSet('sandbox', 'live')][string]$Mode = 'sandbox',
    [string]$WebhookUrl = ''
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$base = 'https://api-m.sandbox.paypal.com'
if ($Mode -eq 'live') { $base = 'https://api-m.paypal.com' }
if (-not $WebhookUrl) {
    $WebhookUrl = 'https://domark-preview.vercel.app/api/paypal/webhook'
    if ($Mode -eq 'live') { $WebhookUrl = 'https://domark.xyz/api/paypal/webhook' }
}
$suffix = $Mode.ToUpper()
$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root '.env'

# The events web/server/app.ts acts on.
$events = 'BILLING.SUBSCRIPTION.ACTIVATED', 'BILLING.SUBSCRIPTION.UPDATED',
    'BILLING.SUBSCRIPTION.RE-ACTIVATED', 'BILLING.SUBSCRIPTION.CANCELLED',
    'BILLING.SUBSCRIPTION.SUSPENDED', 'BILLING.SUBSCRIPTION.EXPIRED',
    'BILLING.SUBSCRIPTION.PAYMENT.FAILED', 'PAYMENT.SALE.COMPLETED',
    'PAYMENT.SALE.REFUNDED', 'PAYMENT.SALE.REVERSED'

$values = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
    if ($line -match '^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$') { $values[$Matches[1]] = $Matches[2].Trim('"', "'") }
}
foreach ($name in "PAYPAL_CLIENT_ID_$suffix", "PAYPAL_CLIENT_SECRET_$suffix") {
    if (-not $values[$name]) { throw "$name is missing in .env" }
}

function Save-EnvValue([string]$Name, [string]$Value) {
    $text = [IO.File]::ReadAllText($envFile)
    if ($text.Length -gt 0 -and -not $text.EndsWith("`n")) { $text += "`n" }
    $text += "$Name=$Value`n"
    [IO.File]::WriteAllText($envFile, $text, (New-Object Text.UTF8Encoding $false))
    $values[$Name] = $Value
    Write-Host "saved $Name"
}

# Turns a failed call into "call: HTTP status, PayPal error name and issue". No headers, no body dump.
function Invoke-Api([string]$Label, [hashtable]$Request) {
    try {
        $result = Invoke-RestMethod @Request
        Write-Host "OK   $Label"
        return $result
    } catch {
        $status = 'no response'
        $reason = $_.Exception.Message
        $response = $_.Exception.Response
        if ($response) {
            $status = [int]$response.StatusCode
            $raw = $_.ErrorDetails.Message
            if (-not $raw) {
                $stream = $response.GetResponseStream()
                if ($stream.CanSeek) { $stream.Position = 0 }
                $raw = (New-Object IO.StreamReader($stream)).ReadToEnd()
            }
            $reason = 'no error body'
            try {
                $body = $raw | ConvertFrom-Json
                $name = $body.name
                if (-not $name) { $name = $body.error }
                $issues = @($body.details | ForEach-Object { $_.issue } | Where-Object { $_ }) -join ','
                $reason = "$name $issues"
            } catch { }
        }
        Write-Host "FAIL $Label : $status $reason"
        throw "PayPal call failed: $Label"
    }
}

$pair = '{0}:{1}' -f $values["PAYPAL_CLIENT_ID_$suffix"], $values["PAYPAL_CLIENT_SECRET_$suffix"]
$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$token = (Invoke-Api 'get access token' @{
    Method = 'Post'; Uri = "$base/v1/oauth2/token"; Headers = @{ Authorization = "Basic $basic" }
    ContentType = 'application/x-www-form-urlencoded'; Body = 'grant_type=client_credentials'
}).access_token

function Get-PayPal([string]$Label, [string]$Path) {
    Invoke-Api $Label @{ Method = 'Get'; Uri = "$base$Path"; Headers = @{ Authorization = "Bearer $token" } }
}
function New-PayPal([string]$Label, [string]$Path, $Body) {
    Invoke-Api $Label @{
        Method = 'Post'; Uri = "$base$Path"; ContentType = 'application/json'
        Headers = @{ Authorization = "Bearer $token"; Prefer = 'return=representation' }
        Body = ($Body | ConvertTo-Json -Depth 8)
    }
}

Write-Host "mode: $Mode"

$productKey = "PAYPAL_PRODUCT_ID_$suffix"
if (-not $values[$productKey]) {
    $found = (Get-PayPal 'list products' '/v1/catalogs/products?page_size=20').products |
        Where-Object { $_.name -eq 'DoMark' } | Select-Object -First 1
    if (-not $found) {
        $found = New-PayPal 'create product' '/v1/catalogs/products' @{
            name = 'DoMark'; description = 'DoMark subscription'; type = 'SERVICE'; category = 'SOFTWARE'
        }
    }
    Save-EnvValue $productKey $found.id
}

$plans = Get-Content -LiteralPath (Join-Path $root 'web\src\data\plans.json') -Raw | ConvertFrom-Json
foreach ($plan in 'plus', 'pro') {
    $key = "PAYPAL_PLAN_$($plan.ToUpper())_$suffix"
    if ($values[$key]) { Write-Host "$key already set"; continue }
    $price = $plans.$plan.priceUsd
    $title = 'DoMark ' + $plan.Substring(0, 1).ToUpper() + $plan.Substring(1)
    $id = $null
    $existing = (Get-PayPal "list plans for $title" "/v1/billing/plans?product_id=$($values[$productKey])&page_size=20").plans
    foreach ($candidate in $existing | Where-Object { $_.name -eq $title }) {
        $detail = Get-PayPal "read $title" "/v1/billing/plans/$($candidate.id)"
        $cycles = @($detail.billing_cycles)
        if ($detail.status -eq 'ACTIVE' -and $cycles.Count -eq 1 -and $cycles[0].tenure_type -eq 'REGULAR' -and
            $cycles[0].frequency.interval_unit -eq 'MONTH' -and
            [decimal]$cycles[0].pricing_scheme.fixed_price.value -eq [decimal]$price) {
            $id = $detail.id
        }
    }
    if (-not $id) {
        # One REGULAR cycle and no TRIAL cycle: the first charge is immediate.
        $created = New-PayPal "create plan $title (USD $price per month, no trial)" '/v1/billing/plans' @{
            product_id = $values[$productKey]
            name = $title
            description = "$title, monthly"
            billing_cycles = @(@{
                frequency = @{ interval_unit = 'MONTH'; interval_count = 1 }
                tenure_type = 'REGULAR'; sequence = 1; total_cycles = 0
                pricing_scheme = @{ fixed_price = @{ value = $price; currency_code = 'USD' } }
            })
            payment_preferences = @{ auto_bill_outstanding = $true; payment_failure_threshold = 1 }
        }
        $id = $created.id
    }
    Save-EnvValue $key $id
}

$webhookKey = "PAYPAL_WEBHOOK_ID_$suffix"
$hooks = (Get-PayPal 'list webhooks' '/v1/notifications/webhooks').webhooks
$hook = $hooks | Where-Object { $_.url -eq $WebhookUrl } | Select-Object -First 1
if (-not $hook) {
    $hook = New-PayPal "register webhook $WebhookUrl" '/v1/notifications/webhooks' @{
        url = $WebhookUrl
        event_types = @($events | ForEach-Object { @{ name = $_ } })
    }
}
$missing = $events | Where-Object { @($hook.event_types | ForEach-Object { $_.name }) -notcontains $_ }
if ($missing) {
    $all = @($events | ForEach-Object { @{ name = $_ } })
    $patch = ConvertTo-Json -InputObject @(@{ op = 'replace'; path = '/event_types'; value = $all }) -Depth 6
    $null = Invoke-Api "add events to the webhook: $($missing -join ', ')" @{
        Method = 'Patch'; Uri = "$base/v1/notifications/webhooks/$($hook.id)"; ContentType = 'application/json'
        Headers = @{ Authorization = "Bearer $token" }; Body = $patch
    }
}
if (-not $values[$webhookKey]) { Save-EnvValue $webhookKey $hook.id }
elseif ($values[$webhookKey] -ne $hook.id) { throw "$webhookKey in .env does not match the webhook for $WebhookUrl" }
else { Write-Host "$webhookKey already set" }
Write-Host 'done'