import type { Metadata } from 'next';
import { LegalDraftPage } from '@/components/legal-draft-page';
import PrivacyEnglish, { frontmatter as privacyEnglishFrontmatter } from '../../../../content/legal/en/privacy.mdx';
import PrivacyIndonesian, { frontmatter as privacyIndonesianFrontmatter } from '../../../../content/legal/id/privacy.mdx';
import type { AppLocale } from '@/i18n/routing';

type LegalFrontmatter = {
  title: string;
  version: string;
  effectiveDate: string;
};

const documents = {
  en: {
    Content: PrivacyEnglish,
    frontmatter: privacyEnglishFrontmatter as LegalFrontmatter,
  },
  id: {
    Content: PrivacyIndonesian,
    frontmatter: privacyIndonesianFrontmatter as LegalFrontmatter,
  },
} satisfies Record<AppLocale, {
  Content: typeof PrivacyEnglish;
  frontmatter: LegalFrontmatter;
}>;

type PrivacyPageProps = {
  params: Promise<{ locale: string }>;
};

export async function generateMetadata({ params }: PrivacyPageProps): Promise<Metadata> {
  const { locale } = await params;
  const document = documents[locale === 'en' ? 'en' : 'id'];
  return {
    title: `${document.frontmatter.title} | DoMark`,
    robots: { index: false, follow: false },
  };
}

export default async function PrivacyPage({ params }: PrivacyPageProps) {
  const { locale } = await params;
  const document = documents[locale === 'en' ? 'en' : 'id'];
  return <LegalDraftPage {...document} />;
}
