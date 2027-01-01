# Deploying the website (manual)

Automatic deployment is off on purpose: `web/vercel.json` sets
`git.deploymentEnabled: false`, so a push or merge never publishes the site.

Vercel project: `domark` (root directory `web`, framework Astro, Node 24).
Domain: https://domark.xyz

## Before deploying

1. Merge the change into `main` and wait for the `web` check to pass.
2. If an inline script changed: in `web/`, run `npm run build && npm run hosting`
   and commit `vercel.json`. The tests fail when its CSP hashes are stale.

## Deploy from the Vercel dashboard

1. Open the `domark` project, tab Deployments.
2. Choose Create Deployment.
3. Enter the branch `main` (or a commit SHA) and confirm it targets Production.

For a preview, enter a feature branch instead.

## Check after deploying

1. https://domark.xyz/id/ and https://domark.xyz/en/ load.
2. `curl -sI https://domark.xyz/apk` returns 307 to the latest `DoMark.apk`.
3. `curl -sI https://domark.xyz/en/missing` returns 404.

## Roll back

Deployments tab, open the previous production deployment, choose Instant Rollback.

## Release data

**v0.1.1, required:** set `effectiveDate` in `web/src/data/legal.json` to the v0.1.1
release date (YYYY-MM-DD) as part of that release. The owner approved Privacy and
Terms (id and en) on 2026-12-26, and the Google sign-in paragraph in Privacy (without
the token phrase) on 2026-12-31, and the in-app update, profile photo and refund
additions on 2027-01-01, with that date as their effective date. Leave it
`null` until then. The app and the site read the same file, so set it before
building the release APK.

`web/src/data/release.json` and `web/src/data/changelog.ts` are filled by hand
for each release. `release.json` is also the update feed of the app (`/release.json`):
`versionCode` is the number after `+` in `pubspec.yaml`, and `sha256` and `sizeBytes`
must be those of the uploaded `DoMark.apk`, or installed apps will refuse the update.
Deploy the website only after the GitHub release is published. A release asset must be named `DoMark.apk` so `/apk` works.

## Backend environment (accounts and subscriptions)

Set these in the Vercel project (Settings > Environment Variables). Preview and Production are separate.

### Production (PayPal live)

| Name | Value |
| --- | --- |
| `DATABASE_URL` | Neon connection string |
| `BETTER_AUTH_SECRET` | long random string |
| `RESEND_API_KEY` | Resend key |
| `EMAIL_FROM` | `DoMark <no-reply@domark.xyz>` |
| `APP_BASE_URL` | `https://domark.xyz` |
| `PAYPAL_MODE` | `live` |
| `PAYPAL_CLIENT_ID_LIVE` | from the Live REST app |
| `PAYPAL_CLIENT_SECRET_LIVE` | from the Live REST app |
| `PAYPAL_PLAN_PLUS_LIVE` | written to `.env` by the setup script |
| `PAYPAL_PLAN_PRO_LIVE` | written to `.env` by the setup script |
| `PAYPAL_WEBHOOK_ID_LIVE` | written to `.env` by the setup script |
| `BILLING_ENABLED` | `false` until selling is approved, then `true` |
| `PUBLIC_BILLING` | `false` until selling is approved, then `true` |
| `GITHUB_WEBHOOK_SECRET` | for the changelog webhook |
| `GOOGLE_CLIENT_ID` | the Web client id under Google sign-in |

`PAYPAL_PRODUCT_ID_LIVE` is only used by the setup script. Enter values without quotes.
Do not add any `*_SANDBOX` variable to Production.

### Preview (PayPal sandbox)

Same names, with `PAYPAL_MODE` unset or `sandbox` and the `PAYPAL_*_SANDBOX` variables.
An unknown `PAYPAL_MODE` or a missing variable for the chosen mode makes the whole API answer
503 `not_configured` while `BILLING_ENABLED=true`.

Preferably give Preview its own Neon database. Rows are tagged `sandbox` or `live`, so a shared
database grants nothing across modes, but test data and real accounts would still live together.

### PayPal setup

`tools/paypal_setup.ps1 -Mode live` creates the product, the Plus and Pro plans (monthly, no
trial) and the webhook `https://domark.xyz/api/paypal/webhook`, and writes their ids to `.env`.
It can be run again safely. Without `-Mode` it works on sandbox.

### Deploy order for live payments

1. The deployment migrates the database by itself (see Database migrations). The Live change adds the `mode` column; rows that already exist count as sandbox.
2. Set the Production variables above with `BILLING_ENABLED=false` and `PUBLIC_BILLING=false`.
3. Deploy `main` to Production. Check that `/api/health` answers `{"ok":true,"billing":false}`.
4. When selling is approved, set `BILLING_ENABLED=true` and `PUBLIC_BILLING=true`, then deploy again.
5. Check `/api/health` shows `"billing":true`, and that an unsigned POST to
   `/api/paypal/webhook` answers 400.
6. Make one real purchase with your own PayPal account (not the business account that receives
   the money), check the plan in the app, cancel, and refund it in PayPal.
7. Release v0.1.1: build the APK with `--dart-define=DOMARK_BILLING=true` after setting the
   legal effective date (see Release data).

## Google sign-in

The app gets an ID token from Android and the server verifies it, so there is no client
secret and no redirect URL.

Web client id (public, not a secret):

```
901162604780-laige7cv4e4dblb6ka1r2jntfq5b9dd1.apps.googleusercontent.com
```

It is the value of `GOOGLE_CLIENT_ID` on the server and of the app's build flag:

```
flutter build apk --release --flavor production --target-platform android-arm64 \
  --dart-define=DOMARK_BILLING=true \
  --dart-define=DOMARK_GOOGLE_CLIENT_ID=901162604780-laige7cv4e4dblb6ka1r2jntfq5b9dd1.apps.googleusercontent.com
```

The Google Cloud project `DoMark` has (consent screen External, in Testing: only listed test
users can sign in until it is published):

- one OAuth client of type **Web application**. Its client id goes into `GOOGLE_CLIENT_ID`
  on the server and `--dart-define=DOMARK_GOOGLE_CLIENT_ID=` in the app build.
- one **Android** client for each package and signing certificate that must sign in:
  - `com.domark.domark`, release certificate SHA-1
    `32:95:F2:E8:60:71:F3:F0:AC:29:5A:47:B1:FD:D4:F6:AF:B7:3D:7C`
  - `com.domark.domark.validation.keystore.lifecycle`, debug certificate SHA-1
    `61:E5:40:24:4D:B0:43:59:CD:5B:1E:11:EC:99:35:AC:6A:D5:D6:39` (test builds only)

The website has no login page. Its delete-account page removes a Google account with a code
sent by email.

## Database migrations

Vercel runs `npm run vercel-build`, which migrates the database of that environment
(`DATABASE_URL`) before building. Migrations only add tables and columns and are safe to
run again. A failed migration fails the deployment, so the old code keeps serving.
