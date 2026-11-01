import { getTranslations } from 'next-intl/server';
import { ReleaseMarkdown } from '@/components/release-markdown';
import type { AppLocale } from '@/i18n/routing';
import { fetchReleases, releaseBodyForLocale } from '@/lib/releases/fetch-releases';
import type { Release } from '@/lib/releases/types';

export default async function ChangelogPage({ params }: { params: Promise<{ locale: string }> }) {
  const { locale } = await params as { locale: AppLocale };
  const t = await getTranslations('changelog');
  let releases: Release[];
  let failed = false;
  try {
    releases = await fetchReleases();
  } catch {
    failed = true;
    releases = [];
  }

  return (
    <div className="page-width content-page">
      <header className="content-page-heading">
        <p className="eyebrow">{t('eyebrow')}</p>
        <h1>{t('title')}</h1>
        <p>{t('description')}</p>
      </header>
      {failed ? (
        <p className="empty-state">{t('unavailable')} <a href="https://github.com/alfzilham/DoMark-Mobile/releases" rel="noopener noreferrer">{t('githubReleases')}</a>.</p>
      ) : releases.length === 0 ? (
        <p className="empty-state">{t('empty')}</p>
      ) : (
        <div className="release-list">
          {releases.map((release, index) => (
            <article className="release-card" id={`release-${release.tagName.replace(/[^a-zA-Z0-9-_]/g, '-')}`} key={release.tagName}>
              <div className="release-heading">
                <div>
                  <p className="release-tag">{release.tagName} {index === 0 && <span className="release-badge">{t('latest')}</span>} {release.prerelease && <span className="release-badge">{t('prerelease')}</span>}</p>
                  <h2>{release.name}</h2>
                </div>
                <time dateTime={release.publishedAt}>{new Intl.DateTimeFormat(locale === 'id' ? 'id-ID' : 'en-US', { dateStyle: 'long' }).format(new Date(release.publishedAt))}</time>
              </div>
              <ReleaseMarkdown source={releaseBodyForLocale(release.body, locale)} />
              <a href={release.htmlUrl} rel="noopener noreferrer">{t('viewGitHub')}</a>
            </article>
          ))}
        </div>
      )}
      <a className="text-link" href="https://github.com/alfzilham/DoMark-Mobile/releases" rel="noopener noreferrer">{t('allReleases')}</a>
    </div>
  );
}
