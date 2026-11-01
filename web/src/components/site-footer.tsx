import { Mail, MessageCircle } from 'lucide-react';
import { getTranslations } from 'next-intl/server';
import { Link } from '@/i18n/navigation';
import type { AppLocale } from '@/i18n/routing';
import { ThemeLogo } from './theme-logo';

export async function SiteFooter({ locale }: { locale: AppLocale }) {
  const t = await getTranslations('footer');
  const year = new Date().getFullYear();

  return (
    <footer className="site-footer">
      <div className="footer-grid page-width">
        <div className="footer-brand">
          <Link href="/" aria-label="DoMark">
            <ThemeLogo />
          </Link>
        </div>
        <div className="footer-column">
          <h2>{t('product')}</h2>
          <a href={`/${locale}#features`}>{t('features')}</a>
          <a href={`/${locale}#how-it-works`}>{t('howItWorks')}</a>
          <a href={`/${locale}#faq`}>{t('faq')}</a>
        </div>
        <div className="footer-column">
          <h2>{t('resources')}</h2>
          <a href={`/${locale}/docs`}>{t('docs')}</a>
          <a href={`/${locale}/changelog`}>{t('changelog')}</a>
          <a href="https://github.com/alfzilham/DoMark-Mobile" rel="noopener noreferrer">{t('github')}</a>
        </div>
        <div className="footer-column footer-contact">
          <h2>{t('contact')}</h2>
          <a href="mailto:alfizilham@gmail.com"><Mail aria-hidden="true" size={17} />alfizilham@gmail.com</a>
          <a href="https://wa.me/6287822065257" rel="noopener noreferrer"><MessageCircle aria-hidden="true" size={17} />WhatsApp</a>
          <a href="https://github.com/alfzilham" rel="noopener noreferrer">
            <svg aria-hidden="true" width="17" height="17" viewBox="0 0 24 24" fill="currentColor">
              <path d="M12 1.25a10.75 10.75 0 0 0-3.4 20.95c.54.1.74-.23.74-.52v-1.9c-3.02.66-3.66-1.28-3.66-1.28-.49-1.25-1.2-1.58-1.2-1.58-.98-.67.08-.66.08-.66 1.08.08 1.65 1.11 1.65 1.11.96 1.64 2.52 1.17 3.13.9.1-.7.38-1.17.68-1.44-2.41-.27-4.95-1.2-4.95-5.36 0-1.18.42-2.15 1.11-2.9-.11-.27-.48-1.38.1-2.87 0 0 .9-.29 2.95 1.1a10.25 10.25 0 0 1 5.37 0c2.05-1.39 2.95-1.1 2.95-1.1.58 1.49.21 2.6.1 2.87.69.75 1.1 1.72 1.1 2.9 0 4.17-2.54 5.08-4.96 5.35.39.34.73.99.73 2v2.96c0 .29.2.63.75.52A10.75 10.75 0 0 0 12 1.25Z" />
            </svg>
            GitHub
          </a>
        </div>
      </div>
      <div className="footer-bottom page-width">
        <span>{t('copyright', { year })}</span>
        <div>
          <Link href="/privacy">{t('privacy')}</Link>
          <Link href="/terms">{t('terms')}</Link>
        </div>
      </div>
    </footer>
  );
}
