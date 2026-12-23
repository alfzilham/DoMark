// Screenshots of the built site at 3 widths x 2 themes, plus basic layout checks.
// Run "npm run build" first. Uses an installed browser: set BROWSER_CHANNEL (default "msedge")
// or BROWSER_PATH. Output goes to .shots/ (ignored by git).
import { mkdir, writeFile } from 'node:fs/promises';
import { chromium } from 'playwright-core';
import { serve } from './serve.mjs';

const widths = [1440, 834, 390];
const themes = ['light', 'dark'];
const pages = {
  landing: '/id/', download: '/id/download/', demo: '/id/demo/', docs: '/id/docs/', article: '/id/docs/first-conversion/',
  search: '/id/docs/search/?q=kuota', 'search-empty': '/id/docs/search/?q=ekspor%20pdf', changelog: '/id/changelog/',
  privacy: '/id/privacy/', terms: '/id/terms/', 404: '/id/nope/', 500: '/id/500/', 'landing-en': '/en/', 'article-en': '/en/docs/daily-quota/',
};

const server = await serve();
const browser = await chromium.launch(
  process.env.BROWSER_PATH ? { executablePath: process.env.BROWSER_PATH } : { channel: process.env.BROWSER_CHANNEL ?? 'msedge' },
);
await mkdir(new URL('../.shots/', import.meta.url), { recursive: true });
const report = [];
for (const theme of themes) {
  for (const width of widths) {
    const context = await browser.newContext({ viewport: { width, height: 900 }, colorScheme: theme, reducedMotion: 'reduce' });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    page.on('console', (m) => m.type() === 'error' && !m.text().includes('404') && errors.push(m.text()));
    for (const [name, url] of Object.entries(pages)) {
      errors.length = 0;
      await page.goto(`http://127.0.0.1:4329${url}`, { waitUntil: 'networkidle' });
      await page.evaluate(() => document.fonts.ready);
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
      await page.screenshot({ path: new URL(`../.shots/${name}-${width}-${theme}.png`, import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1'), fullPage: true });
      report.push({ name, width, theme, overflow, errors: [...errors] });
    }
    await context.close();
  }
}
await browser.close();
server.close();
const bad = report.filter((r) => r.overflow > 0 || r.errors.length);
await writeFile(new URL('../.shots/report.json', import.meta.url), JSON.stringify(report, null, 2));
console.log(`screenshots: ${report.length}, horizontal overflow or script errors: ${bad.length}`);
for (const r of bad) console.log(JSON.stringify(r));
process.exitCode = bad.length ? 1 : 0;
