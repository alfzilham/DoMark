import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const src = fileURLToPath(new URL('../src', import.meta.url));
const walk = (dir: string): string[] =>
  readdirSync(dir).flatMap((n) => (statSync(join(dir, n)).isDirectory() ? walk(join(dir, n)) : [join(dir, n)]));
const files = walk(src).map((f) => [relative(src, f).replace(/\\/g, '/'), readFileSync(f, 'utf8')] as const);
const md = (kind: string, lang: string) =>
  readdirSync(join(src, 'content', kind, lang)).filter((f) => f.endsWith('.md')).sort();
const meta = (kind: string, lang: string, file: string) => {
  const text = readFileSync(join(src, 'content', kind, lang, file), 'utf8');
  return {
    group: /^group: (\w+)$/m.exec(text)?.[1],
    order: /^order: (\d+)$/m.exec(text)?.[1],
    headings: (text.match(/^## /gm) ?? []).length,
  };
};

describe('language parity', () => {
  for (const kind of ['docs', 'legal']) {
    it(`${kind}: both languages have the same files, groups and sections`, () => {
      expect(md(kind, 'en')).toEqual(md(kind, 'id'));
      for (const f of md(kind, 'id')) expect(meta(kind, 'en', f), f).toEqual(meta(kind, 'id', f));
    });
  }
  it('ships 22 documentation articles per language', () => {
    expect(md('docs', 'id')).toHaveLength(22);
  });
});

describe('public content rules', () => {
  const forbidden: [string, RegExp][] = [
    ['OCR', /\bOCR\b/i],
    ['paid tier', /premium|\bpro badge/i],
    ['Google Play', /google play|play store/i],
    ['price', /\bRp ?\d|\$\d{2,}/],
    ['old limit', /\b2 (files|file) (per|a) (day|hari)|\b10 MB\b/i],
  ];
  // Release history may name things the app had before; everything else must not.
  const checked = files.filter(([name]) => name !== 'data/changelog.ts');

  it.each(forbidden)('never mentions %s', (_, pattern) => {
    expect(checked.filter(([, text]) => pattern.test(text)).map(([n]) => n)).toEqual([]);
  });

  it('mentions .xls only to say it is rejected', () => {
    const lines = checked.flatMap(([n, text]) => text.split('\n').filter((l) => /\.xls\b/i.test(l)).map((l) => [n, l] as const));
    expect(lines.length).toBeGreaterThan(0);
    for (const [n, l] of lines) expect(l, n).toMatch(/not (accepted|supported)|tidak (diterima|didukung)/i);
  });

  it('has no upload control anywhere', () => {
    expect(files.filter(([, text]) => /type=["']file["']/.test(text)).map(([n]) => n)).toEqual([]);
  });

  it('has no draft wording in the legal texts', () => {
    for (const [n, text] of files.filter(([n]) => n.startsWith('content/legal/'))) expect(text, n).not.toMatch(/\bdraft\b|\bdraf\b|not in effect|belum berlaku/i);
  });

  it('does not say the APK is unreleased once release.json has one', () => {
    const release = JSON.parse(readFileSync(join(src, 'data/release.json'), 'utf8'));
    if (!release.apkUrl) return;
    const stale = /setelah rilis pertama|after the first release|pertama belum dirilis|first APK has not been released|belum menyertakan APK|do not include an APK/i;
    expect(checked.filter(([, text]) => stale.test(text)).map(([n]) => n)).toEqual([]);
  });

  it('downloads through the stable /apk address', () => {
    expect(readFileSync(join(src, 'views/Download.astro'), 'utf8')).toMatch(/release\.apkUrl \? site\.apk : site\.releases/);
    expect(readFileSync(join(src, 'config/site.ts'), 'utf8')).toContain("apk: 'https://domark.xyz/apk'");
  });

  it('keeps the owner name out of the mockups and the demo', () => {
    const offenders = files.filter(([n, text]) => !n.startsWith('content/legal/') && /alfiz(?!ilham)\b/i.test(text.replace(/alfzilham|alfizilham/gi, '')));
    expect(offenders.map(([n]) => n)).toEqual([]);
  });

  it('shows the same prices as the central plan config', () => {
    const plans = JSON.parse(readFileSync(join(src, 'data/plans.json'), 'utf8'));
    for (const lang of ['id', 'en']) {
      const terms = readFileSync(join(src, 'content/legal', lang, 'terms.md'), 'utf8');
      expect(terms, lang).toContain(`USD ${plans.plus.priceUsd}`);
      expect(terms, lang).toContain(`USD ${plans.pro.priceUsd}`);
    }
  });

  it('names the governing law and the PDP law', () => {
    const read = (lang: string, kind: string) => readFileSync(join(src, 'content/legal', lang, kind), 'utf8');
    expect(read('id', 'terms.md')).toMatch(/hukum Republik Indonesia/);
    expect(read('en', 'terms.md')).toMatch(/law of the Republic of Indonesia/);
    expect(read('id', 'privacy.md')).toMatch(/27 Tahun 2022/);
    expect(read('en', 'privacy.md')).toMatch(/Law Number 27 of 2022/);
  });

  it('states the backup behaviour in both privacy policies', () => {
    const read = (lang: string) => readFileSync(join(src, 'content/legal', lang, 'privacy.md'), 'utf8');
    expect(read('en')).toMatch(/excluded from Android backup/);
    expect(read('en')).toMatch(/do \*?\*?not move to a new phone/);
    expect(read('id')).toMatch(/tidak disertakan dalam cadangan Android/);
    expect(read('id')).toMatch(/tidak berpindah ke ponsel baru/);
  });
});
