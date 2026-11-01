import type { Metadata } from 'next';
import { hasLocale, NextIntlClientProvider } from 'next-intl';
import { getMessages, setRequestLocale } from 'next-intl/server';
import { notFound } from 'next/navigation';
import type { ReactNode } from 'react';
import { SiteFooter } from '@/components/site-footer';
import { SiteHeader } from '@/components/site-header';
import { ThemeProvider } from '@/components/theme-provider';
import { routing } from '@/i18n/routing';
import '../globals.css';

const siteUrl = process.env.NEXT_PUBLIC_SITE_URL;

export const metadata: Metadata = {
  metadataBase: siteUrl ? new URL(siteUrl) : undefined,
  title: 'DoMark',
  description: 'DoMark companion website',
  icons: {
    icon: [
      { url: '/light-theme/icon.ico', type: 'image/x-icon' },
      {
        url: '/dark-theme/icon.ico',
        type: 'image/x-icon',
        media: '(prefers-color-scheme: dark)',
      },
    ],
    apple: '/light-theme/png/app-icon.png',
  },
  openGraph: siteUrl
    ? {
        type: 'website',
        siteName: 'DoMark',
        images: [
          {
            url: '/light-theme/png/logo-lockup.png',
            width: 2172,
            height: 724,
            alt: 'DoMark',
          },
        ],
      }
    : undefined,
};

export function generateStaticParams() {
  return routing.locales.map((locale) => ({ locale }));
}

export default async function LocaleLayout({
  children,
  params,
}: Readonly<{
  children: ReactNode;
  params: Promise<{ locale: string }>;
}>) {
  const { locale } = await params;
  if (!hasLocale(routing.locales, locale)) notFound();
  setRequestLocale(locale);
  const messages = await getMessages();

  return (
    <html lang={locale} suppressHydrationWarning>
      <body>
        <NextIntlClientProvider messages={messages}>
          <ThemeProvider>
            <a className="skip-link" href="#main-content">{messages.common.skipToContent}</a>
            <SiteHeader locale={locale} />
            <main id="main-content">{children}</main>
            <SiteFooter locale={locale} />
          </ThemeProvider>
        </NextIntlClientProvider>
      </body>
    </html>
  );
}
