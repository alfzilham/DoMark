import type { MetadataRoute } from 'next';

export default function sitemap(): MetadataRoute.Sitemap {
  const siteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  if (!siteUrl) return [];
  const base = siteUrl.replace(/\/$/, '');
  const lastModified = new Date();
  return ['en', 'id'].flatMap((locale) => [
    { url: `${base}/${locale}`, lastModified, changeFrequency: 'monthly' as const, priority: 1 },
    { url: `${base}/${locale}/changelog`, lastModified, changeFrequency: 'daily' as const, priority: 0.7 },
  ]);
}
