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
Terms (id and en) on 2026-12-26 with that date as their effective date. Leave it
`null` until then. The app and the site read the same file, so set it before
building the release APK.

`web/src/data/release.json` and `web/src/data/changelog.ts` are filled by hand
for each release. A release asset must be named `DoMark.apk` so `/apk` works.

## Backend environment (accounts and subscriptions)

Set these in the Vercel project (Settings > Environment Variables), Preview and Production separately:
`DATABASE_URL`, `BETTER_AUTH_SECRET`, `RESEND_API_KEY`, `EMAIL_FROM`, `APP_BASE_URL`,
`BILLING_ENABLED`, `PAYPAL_CLIENT_ID_SANDBOX`, `PAYPAL_CLIENT_SECRET_SANDBOX`,
`PAYPAL_PLAN_PLUS_SANDBOX`, `PAYPAL_PLAN_PRO_SANDBOX`, `PAYPAL_WEBHOOK_ID_SANDBOX`,
`GITHUB_WEBHOOK_SECRET`. Keep `BILLING_ENABLED` unset or `false` in Production until Live is approved.
After setting `DATABASE_URL`, create the tables once: `cd web && npm run migrate` with that variable set.
