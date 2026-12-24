import { defineConfig } from 'astro/config';

// Static output only. Locales are prefixed (/id/, /en/) so app deep links stay stable.
export default defineConfig({
  site: 'https://domark.xyz',
  output: 'static',
  trailingSlash: 'ignore',
  compressHTML: true,
  devToolbar: { enabled: false },
  markdown: { syntaxHighlight: false },
});
