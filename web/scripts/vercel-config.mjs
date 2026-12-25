// Writes vercel.json. Run `npm run build && npm run hosting` after changing an inline script.
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
const pages = (d) => readdirSync(d).flatMap((n) => { const p = join(d, n); return statSync(p).isDirectory() ? pages(p) : n.endsWith('.html') ? [p] : []; });
const out = new Set();
for (const f of pages('dist')) for (const m of readFileSync(f, 'utf8').matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/g)) {
  if (/\bsrc=/.test(m[1]) || /application\/(ld\+)?json/.test(m[1]) || !m[2]) continue;
  out.add(`'sha256-${createHash('sha256').update(m[2].replace(/\r\n?/g, '\n')).digest('base64')}'`);
}
const csp = ["default-src 'self'", `script-src 'self' ${[...out].sort().join(' ')}`, "style-src 'self' 'unsafe-inline'", "img-src 'self' data:", "font-src 'self' data:", "connect-src 'self'", "object-src 'none'", "base-uri 'self'", "form-action 'self'", "frame-ancestors 'none'"].join('; ');
const config = {
  $schema: 'https://openapi.vercel.sh/vercel.json',
  git: { deploymentEnabled: false },
  routes: [
    { src: '/(.*)', headers: { 'Content-Security-Policy': csp, 'X-Content-Type-Options': 'nosniff', 'X-Frame-Options': 'DENY', 'Referrer-Policy': 'strict-origin-when-cross-origin', 'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=()' }, continue: true },
    { src: '/apk/?', status: 307, headers: { Location: 'https://github.com/alfzilham/DoMark/releases/latest/download/DoMark.apk' } },
    { src: '/api/(.*)', dest: '/api/index' },
    { handle: 'filesystem' },
    { src: '/en/.*', status: 404, dest: '/en/404/index.html' },
    { src: '/.*', status: 404, dest: '/404.html' },
  ],
};
writeFileSync('vercel.json', JSON.stringify(config, null, 2) + '\n');
console.log(out.size, 'inline script hashes');
