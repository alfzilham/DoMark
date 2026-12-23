export interface SearchEntry {
  url: string;
  title: string;
  description: string;
  group: string;
  text: string;
}

const norm = (s: string) => s.toLowerCase().normalize('NFKD');

/** Every term must appear somewhere; title and description matches rank first. */
export function searchEntries(entries: SearchEntry[], query: string): SearchEntry[] {
  const terms = norm(query).split(/\s+/).filter(Boolean);
  if (terms.length === 0) return [];
  return entries
    .map((e, i) => {
      const title = norm(e.title);
      const desc = norm(e.description);
      const all = `${title} ${desc} ${norm(e.group)} ${norm(e.text)}`;
      if (!terms.every((t) => all.includes(t))) return null;
      const score = terms.reduce((s, t) => s + (title.includes(t) ? 4 : 0) + (desc.includes(t) ? 2 : 0), 0);
      return { e, score, i };
    })
    .filter((x) => x !== null)
    .sort((a, b) => b.score - a.score || a.i - b.i)
    .map((x) => x.e);
}
