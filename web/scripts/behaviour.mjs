// Browser checks for the interactive parts. Run "npm run build" first. Same browser settings as screenshots.mjs.
import assert from 'node:assert/strict';
import { chromium } from 'playwright-core';
import { serve } from './serve.mjs';

const base = 'http://127.0.0.1:4329';
const server = await serve();
const browser = await chromium.launch(
  process.env.BROWSER_PATH ? { executablePath: process.env.BROWSER_PATH } : { channel: process.env.BROWSER_CHANNEL ?? 'msedge' },
);
let failed = 0;
async function check(name, options, fn) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 }, ...options });
  try {
    await fn(await context.newPage());
    console.log(`ok   ${name}`);
  } catch (e) {
    failed++;
    console.log(`FAIL ${name}: ${e.message}`);
  }
  await context.close();
}
const theme = (p) => p.evaluate(() => getComputedStyle(document.body).backgroundColor);

await check('theme toggle switches and persists', { colorScheme: 'light' }, async (p) => {
  await p.goto(`${base}/id/`);
  const before = await theme(p);
  await p.click('#theme-toggle');
  assert.notEqual(await theme(p), before);
  await p.reload();
  assert.equal(await p.getAttribute('html', 'data-theme'), 'dark');
});
await check('language switch keeps the page and translates it', {}, async (p) => {
  await p.goto(`${base}/id/docs/pdf/`);
  await p.click('.lang a[data-lang="en"]');
  await p.waitForURL(`${base}/en/docs/pdf/`);
  assert.equal(await p.textContent('article h1'), 'PDF');
  assert.match(await p.textContent('article .lede'), /contain text/);
});
await check('root follows the browser language', { locale: 'en-US' }, async (p) => {
  await p.goto(`${base}/`);
  await p.waitForURL(`${base}/en/`);
});
await check('root defaults to Indonesian', { locale: 'fr-FR' }, async (p) => {
  await p.goto(`${base}/`);
  await p.waitForURL(`${base}/id/`);
});
await check('search from the docs home finds articles', {}, async (p) => {
  await p.goto(`${base}/id/docs/`);
  await p.fill('.hero input[name="q"]', 'kuota');
  await p.press('.hero input[name="q"]', 'Enter');
  await p.waitForSelector('#results li');
  assert.equal(await p.textContent('#results li a'), 'Kuota harian');
  await p.fill('#q', 'zzzz');
  await p.waitForSelector('#empty:not([hidden])');
  assert.equal(await p.locator('#results li').count(), 0);
});
await check('demo screens switch and stay inert', {}, async (p) => {
  await p.goto(`${base}/en/demo/`);
  await p.click('[data-screen="history"]');
  assert.equal(await p.isVisible('[data-panel="history"]'), true);
  assert.equal(await p.isVisible('[data-panel="onboarding"]'), false);
  assert.equal(await p.locator('input[type="file"]').count(), 0);
  assert.match(await p.textContent('.tip-title'), /UI demo/);
});
await check('mobile menu opens, Escape closes it', { viewport: { width: 390, height: 844 } }, async (p) => {
  await p.goto(`${base}/id/`);
  await p.click('details.menu summary');
  assert.equal(await p.isVisible('details.menu nav'), true);
  await p.keyboard.press('Escape');
  assert.equal(await p.isVisible('details.menu nav'), false);
});
await check('skip link is the first tab stop', {}, async (p) => {
  await p.goto(`${base}/id/`);
  await p.keyboard.press('Tab');
  assert.equal(await p.evaluate(() => document.activeElement.className), 'skip');
});
await check('404 is English under /en/', {}, async (p) => {
  await p.goto(`${base}/en/missing/`);
  assert.equal(await p.getAttribute('html', 'lang'), 'en');
  assert.equal(await p.isVisible('text=Page not found'), true);
});

await browser.close();
server.close();
process.exitCode = failed ? 1 : 0;
