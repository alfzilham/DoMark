import type { APIRoute } from 'astro';
import { docsFor, slugOf } from '../lib/docs';
import { locales, path } from '../i18n';
import { site } from '../config/site';

export const GET: APIRoute = async () => {
  const urls: string[] = [];
  for (const lang of locales) {
    const pages = ['', 'download', 'demo', 'changelog', 'docs', 'privacy', 'terms', 'pricing', 'refund', 'delete-account', ...(await docsFor(lang)).map((d) => `docs/${slugOf(d)}`)];
    urls.push(...pages.map((p) => new URL(path(lang, p), site.url).href));
  }
  const body = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.map((u) => `  <url><loc>${u}</loc></url>`).join('\n')}\n</urlset>\n`;
  return new Response(body, { headers: { 'Content-Type': 'application/xml' } });
};
