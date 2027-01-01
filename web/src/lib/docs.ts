import { getCollection, type CollectionEntry } from 'astro:content';
import type { Locale } from '../i18n';

export const groups = ['start', 'convert', 'formats', 'results', 'limits', 'settings', 'account'] as const;
export const groupIcons: Record<(typeof groups)[number], [string, string]> = {
  start: ['rocket', ''], convert: ['refresh-cw', 'tile-gold'], formats: ['file-text', 'tile-terra'],
  results: ['library', ''], limits: ['gauge', 'tile-gold'], settings: ['life-buoy', 'tile-terra'], account: ['user-round', ''],
};

export type Doc = CollectionEntry<'docs'>;
export const slugOf = (doc: Doc) => doc.id.slice(doc.id.indexOf('/') + 1);

export async function docsFor(lang: Locale): Promise<Doc[]> {
  const all = await getCollection('docs', (d) => d.id.startsWith(`${lang}/`));
  return all.sort((a, b) => a.data.order - b.data.order);
}

/** Markdown to plain words, for the search index. */
export const plainText = (md: string) =>
  md.replace(/```\w*/g, ' ').replace(/\[([^\]]+)\]\([^)]*\)/g, '$1').replace(/[#>*|`-]+/g, ' ').replace(/\s+/g, ' ').trim();
