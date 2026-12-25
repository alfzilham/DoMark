# Creates the DoMark product and the two monthly plans in the PayPal SANDBOX.
# Reads credentials from the root .env and appends the new ids to it.
# Safe to run again: ids that already exist are kept. Never prints secrets.
$ErrorActionPreference = 'Stop'
$base = 'https://api-m.sandbox.paypal.com'
$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root '.env'

$values = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
    if ($line -match '^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$') { $values[$Matches[1]] = $Matches[2].Trim('"', "'") }
}
foreach ($name in 'PAYPAL_CLIENT_ID_SANDBOX', 'PAYPAL_CLIENT_SECRET_SANDBOX') {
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

$pair = '{0}:{1}' -f $values['PAYPAL_CLIENT_ID_SANDBOX'], $values['PAYPAL_CLIENT_SECRET_SANDBOX']
$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$token = (Invoke-RestMethod -Method Post -Uri "$base/v1/oauth2/token" `
    -Headers @{ Authorization = "Basic $basic" } `
    -ContentType 'application/x-www-form-urlencoded' -Body 'grant_type=client_credentials').access_token

function Invoke-PayPal([string]$Path, $Body) {
    Invoke-RestMethod -Method Post -Uri "$base$Path" -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $token"; Prefer = 'return=representation' } `
        -Body ($Body | ConvertTo-Json -Depth 8)
}

if (-not $values['PAYPAL_PRODUCT_ID_SANDBOX']) {
    $product = Invoke-PayPal '/v1/catalogs/products' @{
        name = 'DoMark'; description = 'DoMark subscription'; type = 'SERVICE'; category = 'SOFTWARE'
    }
    Save-EnvValue 'PAYPAL_PRODUCT_ID_SANDBOX' $product.id
}

$plans = Get-Content -LiteralPath (Join-Path $root 'web\src\data\plans.json') -Raw | ConvertFrom-Json
foreach ($plan in 'plus', 'pro') {
    $name = "PAYPAL_PLAN_$($plan.ToUpper())_SANDBOX"
    if ($values[$name]) { Write-Host "$name already set"; continue }
    $price = $plans.$plan.priceUsd
    $title = 'DoMark ' + $plan.Substring(0, 1).ToUpper() + $plan.Substring(1)
    $created = Invoke-PayPal '/v1/billing/plans' @{
        product_id = $values['PAYPAL_PRODUCT_ID_SANDBOX']
        name = $title
        description = "$title, monthly"
        billing_cycles = @(@{
            frequency = @{ interval_unit = 'MONTH'; interval_count = 1 }
            tenure_type = 'REGULAR'; sequence = 1; total_cycles = 0
            pricing_scheme = @{ fixed_price = @{ value = $price; currency_code = 'USD' } }
        })
        payment_preferences = @{ auto_bill_outstanding = $true; payment_failure_threshold = 1 }
    }
    Save-EnvValue $name $created.id
    Write-Host "$title created: USD $price per month, status $($created.status)"
}
