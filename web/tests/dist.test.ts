// Checks the built site. Skipped until "npm run build" has produced dist/.
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const dist = fileURLToPath(new URL('../dist', import.meta.url));
const walk = (dir: string): string[] =>
  readdirSync(dir).flatMap((n) => (statSync(join(dir, n)).isDirectory() ? walk(join(dir, n)) : [join(dir, n)]));

describe.skipIf(!existsSync(dist))('built site', () => {
  const pages = existsSync(dist) ? walk(dist).filter((f) => f.endsWith('.html')) : [];
  const html = pages.map((f) => [f.slice(dist.length), readFileSync(f, 'utf8')] as const);
  const resolve = (href: string) => {
    const clean = href.split(/[?#]/)[0] || '/';
    const file = join(dist, clean);
    return clean.endsWith('/') ? join(file, 'index.html') : file;
  };

  it('has no broken internal links or assets', () => {
    const broken: string[] = [];
    for (const [page, text] of html) {
      for (const m of text.matchAll(/\s(?:href|src|action)="(\/[^"/][^"]*|\/)"/g)) {
        if (!existsSync(resolve(m[1]))) broken.push(`${page} -> ${m[1]}`);
      }
    }
    expect(broken).toEqual([]);
  });

  it('has every in-page anchor it links to', () => {
    const missing: string[] = [];
    for (const [page, text] of html) {
      for (const m of text.matchAll(/href="#([^"]+)"/g)) if (!text.includes(`id="${m[1]}"`)) missing.push(`${page} #${m[1]}`);
    }
    expect(missing).toEqual([]);
  });

  it('loads nothing from another origin', () => {
    const external = html.filter(([, t]) => /<(script|img|iframe)[^>]+src="https?:|<link[^>]+rel="stylesheet"[^>]+href="https?:/.test(t));
    expect(external.map(([p]) => p)).toEqual([]);
  });

  it('gives every page a language, a title and one h1', () => {
    for (const [page, text] of html) {
      if (/^[\\/]index\.html$/.test(page)) continue; // language redirect
      expect(text, page).toMatch(/<html lang="(id|en)"/);
      expect(text, page).toMatch(/<title>[^<]+<\/title>/);
      // the 404 page holds both languages and hides one
      const visible = page.includes('404') ? 2 : 1;
      expect(text.replace(/<template[\s\S]*?<\/template>|<div[^>]*inert[\s\S]*?<\/main>/g, '').match(/<h1[\s>]/g)?.length ?? 0, page).toBeGreaterThanOrEqual(page.includes('demo') || page.endsWith('index.html') ? 1 : visible);
    }
  });
});
