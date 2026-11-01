import type { Metadata } from 'next';
import { getTranslations } from 'next-intl/server';
import { GradientAsciiLoader } from '@/components/react-bits/gradient-ascii-loader';
import { Link } from '@/i18n/navigation';
import { ThemeLogo } from '@/components/theme-logo';

export async function generateMetadata(): Promise<Metadata> {
  return { title: 'Coming Soon | DoMark', robots: { index: false, follow: false } };
}

export default async function ConvertFilePlaceholder() {
  const t = await getTranslations('placeholder');
  return (
    <div className="coming-soon-page">
      <GradientAsciiLoader className="coming-soon-ascii" />
      <div className="coming-soon-content">
        <ThemeLogo asset="logo-mark" className="coming-soon-logo" />
        <h1>Coming Soon</h1>
        <Link className="button button-secondary" href="/">{t('backHome')}</Link>
      </div>
    </div>
  );
}
