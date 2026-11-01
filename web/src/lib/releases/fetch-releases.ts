import 'server-only';
import type { Release } from './types';

const API_URL = 'https://api.github.com/repos/alfzilham/DoMark-Mobile/releases?per_page=30';

export async function fetchReleases(): Promise<Release[]> {
  const token = process.env.GITHUB_TOKEN;
  const response = await fetch(API_URL, {
    headers: {
      Accept: 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    next: { revalidate: 3600, tags: ['releases'] },
  });
  if (!response.ok) throw new Error(`GitHub Releases returned ${response.status}`);

  const data: unknown = await response.json();
  if (!Array.isArray(data)) throw new Error('GitHub Releases response was not a list');

  return data
    .filter((item): item is Record<string, unknown> => typeof item === 'object' && item !== null)
    .filter((item) => item.draft !== true)
    .slice(0, 30)
    .flatMap((item): Release[] => {
      if (
        typeof item.tag_name !== 'string' ||
        typeof item.html_url !== 'string' ||
        typeof item.published_at !== 'string'
      ) return [];
      return [{
        tagName: item.tag_name,
        name: typeof item.name === 'string' && item.name ? item.name : item.tag_name,
        publishedAt: item.published_at,
        prerelease: item.prerelease === true,
        htmlUrl: item.html_url,
        body: typeof item.body === 'string' ? item.body : '',
      }];
    });
}

export function releaseBodyForLocale(body: string, locale: 'en' | 'id'): string {
  const headings = [...body.matchAll(/^##\s+(English|Bahasa Indonesia)\s*$/gim)];
  if (headings.length === 0) return body;
  const wanted = locale === 'en' ? 'English' : 'Bahasa Indonesia';
  const index = headings.findIndex((heading) => heading[1]?.toLowerCase() === wanted.toLowerCase());
  if (index === -1) return body;
  const start = headings[index].index! + headings[index][0].length;
  const end = headings[index + 1]?.index ?? body.length;
  return body.slice(start, end).trim();
}
