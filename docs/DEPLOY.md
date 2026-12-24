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

`web/src/data/release.json` and `web/src/data/changelog.ts` are filled by hand
for each release. A release asset must be named `DoMark.apk` so `/apk` works.
