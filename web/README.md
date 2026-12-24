# DoMark website

Static site built with Astro. No backend, no login, no tracking. Domain: domark.xyz.

## Commands

```bash
npm ci --include=dev   # install (Node 22.23.4 or newer)
npm run dev       # local dev server
npm run typecheck # astro check
npm run lint
npm test          # run "npm run build" first to include the built-site checks
npm run build     # output in dist/
npm run preview
npm run behaviour   # browser checks, needs dist/
npm run screenshots # 3 widths x 2 themes into .shots/, needs dist/
```

If `NODE_ENV=production` is set on your machine, a plain `npm ci` skips the dev tools, so keep `--include=dev`.

The two browser scripts use an installed Microsoft Edge. Set `BROWSER_CHANNEL` or `BROWSER_PATH` to use another browser.

## Where to change things

| What | File |
| --- | --- |
| Contacts, limits, repository | `src/config/site.ts` |
| Release version, size, hashes, APK link | `src/data/release.json` |
| Page text (ID and EN) | `src/i18n/id.ts`, `src/i18n/en.ts` |
| Documentation articles | `src/content/docs/{id,en}/` |
| Privacy Policy and Terms (also bundled into the app) | `src/content/legal/{id,en}/` |
| Effective date of both (set when published) | `src/data/legal.json` |
| Release notes | `src/data/changelog.ts` |
| Design tokens | `src/styles/tokens.css` (see `docs/DESIGN.md`) |
| UI demo screens | `src/demo/` |

Every article and legal page must exist in both languages. The tests fail otherwise.

`docs/` in this folder holds older planning documents for the previous Next.js site.

## Hosting

`vercel.json` holds the security headers, the `/apk` redirect (the `DoMark.apk`
asset of the latest GitHub release) and the 404 pages. It is generated: run
`npm run build && npm run hosting` after changing an inline script, and
`npm test` fails if the Content-Security-Policy hashes are out of date.

