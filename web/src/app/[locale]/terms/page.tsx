import type { Metadata } from 'next';
import { LegalDraftPage } from '@/components/legal-draft-page';
import TermsEnglish, { frontmatter as termsEnglishFrontmatter } from '../../../../content/legal/en/terms.mdx';
import TermsIndonesian, { frontmatter as termsIndonesianFrontmatter } from '../../../../content/legal/id/terms.mdx';
import type { AppLocale } from '@/i18n/routing';

type LegalFrontmatter = {
  title: string;
  version: string;
  effectiveDate: string;
};

const documents = {
  en: {
    Content: TermsEnglish,
    frontmatter: termsEnglishFrontmatter as LegalFrontmatter,
  },
  id: {
    Content: TermsIndonesian,
    frontmatter: termsIndonesianFrontmatter as LegalFrontmatter,
  },
} satisfies Record<AppLocale, {
  Content: typeof TermsEnglish;
  frontmatter: LegalFrontmatter;
}>;

type TermsPageProps = {
  params: Promise<{ locale: string }>;
};

export async function generateMetadata({ params }: TermsPageProps): Promise<Metadata> {
  const { locale } = await params;
  const document = documents[locale === 'en' ? 'en' : 'id'];
  return {
    title: `${document.frontmatter.title} | DoMark`,
    robots: { index: false, follow: false },
  };
}

export default async function TermsPage({ params }: TermsPageProps) {
  const { locale } = await params;
  const document = documents[locale === 'en' ? 'en' : 'id'];
  return <LegalDraftPage {...document} />;
}
