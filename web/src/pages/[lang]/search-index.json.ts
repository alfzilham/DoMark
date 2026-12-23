import type { APIRoute } from 'astro';
import { docsFor, slugOf, plainText } from '../../lib/docs';
import { localePaths, path, t, type Locale } from '../../i18n';

export const getStaticPaths = localePaths;

export const GET: APIRoute = async ({ params }) => {
  const lang = params.lang as Locale;
  const entries = (await docsFor(lang)).map((doc) => ({
    url: path(lang, `docs/${slugOf(doc)}`),
    title: doc.data.title,
    description: doc.data.description,
    group: t(lang).docs.groups[doc.data.group],
    text: plainText(doc.body ?? ''),
  }));
  return new Response(JSON.stringify(entries), { headers: { 'Content-Type': 'application/json' } });
};
