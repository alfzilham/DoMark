// Hosting rules in vercel.json: security headers, /apk, and the English 404.
// Needs a built site, so run `npm run build` first (CI does).
import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

interface Route {
  src?: string;
  handle?: string;
  status?: number;
  dest?: string;
  continue?: boolean;
  headers?: Record<string, string>;
}
const root = fileURLToPath(new URL('..', import.meta.url));
const config = JSON.parse(readFileSync(join(root, 'vercel.json'), 'utf8')) as { routes?: Route[] };
const routes = config.routes ?? [];
const headers = routes.find((r) => r.continue && r.src === '/(.*)')?.headers ?? {};
const dist = join(root, 'dist');

const pages = (dir: string): string[] =>
  readdirSync(dir).flatMap((n) => {
    const p = join(dir, n);
    if (statSync(p).isDirectory()) return pages(p);
    return n.endsWith('.html') ? [p] : [];
  });

/** sha256 of every executable inline script, as CSP writes it. */
const inlineHashes = () => {
  const out = new Set<string>();
  for (const file of pages(dist)) {
    for (const m of readFileSync(file, 'utf8').matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/g)) {
      const [, attributes, body] = m;
      // Browsers normalize line endings before hashing.
      if (/\bsrc=/.test(attributes!) || /application\/(ld\+)?json/.test(attributes!) || !body) continue;
      out.add(`'sha256-${createHash('sha256').update(body.replace(/\r\n?/g, '\n')).digest('base64')}'`);
    }
  }
  return [...out].sort();
};

describe('hosting rules', () => {
  it('sends the security headers on every path', () => {
    expect(headers['X-Content-Type-Options']).toBe('nosniff');
    expect(headers['X-Frame-Options']).toBe('DENY');
    expect(headers['Referrer-Policy']).toBe('strict-origin-when-cross-origin');
    expect(headers['Permissions-Policy']).toContain('camera=()');
    expect(headers['Content-Security-Policy']).toContain("default-src 'self'");
    expect(headers['Content-Security-Policy']).toContain("frame-ancestors 'none'");
  });

  it('allows exactly the inline scripts the build produces', () => {
    expect(existsSync(dist), 'run npm run build first').toBe(true);
    const policy = headers['Content-Security-Policy'] ?? '';
    const script = /script-src ([^;]+)/.exec(policy)?.[1] ?? '';
    expect(script.split(' ').filter((s) => s.startsWith("'sha256-")).sort()).toEqual(inlineHashes());
    expect(script).not.toContain('unsafe-inline');
  });

  it('serves the English 404 under /en/ after real files', () => {
    const files = routes.findIndex((r) => r.handle === 'filesystem');
    const en = routes.findIndex((r) => r.src === '/en/.*');
    expect(files).toBeGreaterThanOrEqual(0);
    expect(en).toBeGreaterThan(files);
    expect(routes[en]).toMatchObject({ status: 404, dest: '/en/404/index.html' });
  });

  it('redirects /apk to the DoMark.apk asset of the latest release', () => {
    const apk = routes.find((r) => r.src === '/apk/?');
    expect(apk?.status).toBe(307);
    expect(apk?.headers?.Location).toBe('https://github.com/alfzilham/DoMark/releases/latest/download/DoMark.apk');
  });
});

describe('database migrations', () => {
  // A database that misses a column makes every signed-in request fail.
  it('run on every Vercel build, before the site is built', () => {
    const pkg = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')) as { scripts: Record<string, string> };
    expect(pkg.scripts['vercel-build']).toBe('npm run migrate && npm run build');
  });
});
