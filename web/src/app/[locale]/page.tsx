import type { Metadata } from 'next';
import { getTranslations } from 'next-intl/server';
import { routing } from '@/i18n/routing';
import { GradientAsciiLoader } from '@/components/react-bits/gradient-ascii-loader';
import { FoldText, SplitText, TechText } from '@/components/react-bits/text-entrances';
import { SplashScreen } from '@/components/react-bits/splash-screen';
import { Link } from '@/i18n/navigation';
import { PlayTestimonials } from '@/components/play-feedback';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!routing.locales.includes(locale as (typeof routing.locales)[number])) return {};
  const t = await getTranslations({ locale, namespace: 'landing' });
  const siteUrl = process.env.NEXT_PUBLIC_SITE_URL;
  return {
    title: t('metaTitle'),
    description: t('metaDescription'),
    alternates: siteUrl ? {
      canonical: `/${locale}`,
      languages: { en: '/en', id: '/id', 'x-default': '/' },
    } : undefined,
  };
}

function PlayStoreButton({ label, comingSoon }: { label: string; comingSoon: string }) {
  const playStoreUrl = process.env.NEXT_PUBLIC_PLAY_STORE_URL;
  if (!playStoreUrl) {
    return <button className="button button-primary" type="button" disabled>{label}<small>{comingSoon}</small></button>;
  }
  return <a className="button button-primary" href={playStoreUrl} rel="noopener noreferrer">{label}</a>;
}

export default async function HomePage() {
  const t = await getTranslations('landing');

  return (
    <>
      <SplashScreen />
      <section className="hero" id="top">
        <GradientAsciiLoader className="hero-art" />
        <div className="hero-content page-width">
          <p className="eyebrow">{t('eyebrow')}</p>
          <TechText className="hero-title">{t('title')}</TechText>
          <FoldText className="hero-subtitle">{t('subtitle')}</FoldText>
          <SplitText className="hero-description">{t('description')}</SplitText>
          <div className="hero-actions">
            <PlayStoreButton label={t('playStore')} comingSoon={t('comingSoon')} />
            <Link className="button button-secondary" href="/docs">{t('readDocs')}</Link>
          </div>
        </div>
      </section>

      <section className="content-section page-width" id="about">
        <p className="eyebrow">{t('aboutEyebrow')}</p>
        <h2>{t('aboutTitle')}</h2>
        <p className="section-lead">{t('aboutDescription')}</p>
      </section>

      <section className="content-section section-muted" id="how-it-works">
        <div className="page-width">
          <p className="eyebrow">{t('howEyebrow')}</p>
          <h2>{t('howTitle')}</h2>
          <ol className="steps-grid">
            {(['Choose', 'Convert', 'Use'] as const).map((step, index) => (
              <li className="step-card" key={step}>
                <span className="step-number">0{index + 1}</span>
                <h3>{t(`step${step}Title`)}</h3>
                <p>{t(`step${step}Description`)}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section className="content-section page-width" id="features">
        <p className="eyebrow">{t('featuresEyebrow')}</p>
        <h2>{t('featuresTitle')}</h2>
        <div className="feature-grid">
          {(['featureOne', 'featureTwo', 'featureThree'] as const).map((key) => (
            <article className="feature-card" key={key}>
              <span aria-hidden="true" className="feature-mark">0</span>
              <h3>{t(`${key}Title`)}</h3>
              <p>{t(`${key}Description`)}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="content-section section-muted" id="formats">
        <div className="page-width">
          <p className="eyebrow">{t('formatsEyebrow')}</p>
          <h2>{t('formatsTitle')}</h2>
          <ul className="format-list">
            <li>DOCX</li><li>PPTX</li><li>XLSX</li><li>PDF</li>
          </ul>
        </div>
      </section>

      <section className="content-section page-width" id="on-device">
        <p className="eyebrow">{t('privacyEyebrow')}</p>
        <h2>{t('privacyTitle')}</h2>
        <p className="section-lead">{t('privacyDescription')}</p>
      </section>

      <section className="content-section pricing-section" id="free-vs-premium">
        <div className="page-width">
          <p className="eyebrow">{t('pricingEyebrow')}</p>
          <h2>{t('pricingTitle')}</h2>
          <div className="price-card">
            <article>
              <h3>{t('freePlan')}</h3>
              <p>{t('freePlanDetails')}</p>
            </article>
            <article>
              <h3>{t('premiumPlan')}</h3>
              <p className="price"><del>Rp34.999</del> <strong>Rp13.999</strong></p>
              <p>{t('premiumDetails')}</p>
            </article>
          </div>
        </div>
      </section>

      <PlayTestimonials
        snapshot={null}
        labels={{ title: t('testimonialTitle'), source: t('testimonialSource') }}
      />

      <section className="content-section section-muted" id="faq">
        <div className="page-width">
          <p className="eyebrow">{t('faqEyebrow')}</p>
          <h2>{t('faqTitle')}</h2>
          <div className="faq-grid">
            {(['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten'] as const).map((number) => (
              <details className="faq-item" key={number}>
                <summary>{t(`faq${number}`)}</summary>
                {number !== 'Nine' && <p>{t(`faqAnswer${number}`)}</p>}
              </details>
            ))}
          </div>
          <Link className="text-link" href="/docs/help/faq">{t('faqMore')}</Link>
        </div>
      </section>

      <section className="closing-cta page-width" id="get-the-app">
        <h2>{t('closingTitle')}</h2>
        <p>{t('closingDescription')}</p>
        <PlayStoreButton label={t('playStore')} comingSoon={t('comingSoon')} />
      </section>
    </>
  );
}
