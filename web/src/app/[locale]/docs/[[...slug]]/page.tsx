import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { getTranslations } from 'next-intl/server';
import { DocsBody, DocsDescription, DocsPage as FumadocsPage, DocsTitle } from 'fumadocs-ui/layouts/docs/page';
import type { AppLocale } from '@/i18n/routing';
import { source } from '@/lib/source';

type PageParams = {
  locale: AppLocale;
  slug?: string[];
};

export function generateStaticParams() {
  return [
    { locale: 'id', slug: [] },
    { locale: 'en', slug: [] },
    ...source.generateParams('slug', 'locale'),
  ];
}

export async function generateMetadata({
  params,
}: {
  params: Promise<PageParams>;
}): Promise<Metadata> {
  const { locale, slug = [] } = await params;
  const page = source.getPage(slug, locale);
  if (!page && slug.length > 0) notFound();
  if (!page) {
    const t = await getTranslations({ locale, namespace: 'docs' });
    return {
      title: t('title') + ' | DoMark Docs',
      description: t('empty'),
      robots: { index: false, follow: false },
    };
  }

  return {
    title: page.data.title + ' | DoMark Docs',
    description: page.data.description,
    robots: page.data.status === 'planned'
      ? { index: false, follow: false }
      : undefined,
  };
}

export default async function DocumentationPage({
  params,
}: {
  params: Promise<PageParams>;
}) {
  const { locale, slug = [] } = await params;
  const page = source.getPage(slug, locale);
  if (!page && slug.length > 0) notFound();
  if (!page) {
    const t = await getTranslations({ locale, namespace: 'docs' });
    return (
      <FumadocsPage>
        <DocsTitle>{t('title')}</DocsTitle>
        <DocsBody><p>{t('empty')}</p></DocsBody>
      </FumadocsPage>
    );
  }

  const Content = page.data.body;

  return (
    <FumadocsPage toc={page.data.toc}>
      <DocsTitle>{page.data.title}</DocsTitle>
      <DocsDescription>{page.data.description}</DocsDescription>
      {page.data.status === 'planned' && (
        <p className="planned-banner" role="status">
          {locale === 'en' ? 'Planned, not released' : 'Direncanakan, belum dirilis'}
        </p>
      )}
      <DocsBody>
        <Content />
      </DocsBody>
    </FumadocsPage>
  );
}
