'use client';

import { ChevronDown, Menu, X } from 'lucide-react';
import { useTranslations } from 'next-intl';
import { useEffect, useRef, useState } from 'react';
import { Link } from '@/i18n/navigation';
import type { AppLocale } from '@/i18n/routing';
import { LocaleSwitcher } from './locale-switcher';
import { ThemeToggle } from './theme-toggle';
import { PlayRating } from './play-feedback';
import { ThemeLogo } from './theme-logo';

type NavigationLink = { label: string; href: string };
const isProduction = process.env.NODE_ENV === 'production';

export function SiteHeader({ locale }: { locale: AppLocale }) {
  const t = useTranslations('navigation');
  const headerRef = useRef<HTMLElement>(null);
  const [hidden, setHidden] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    let previousY = window.scrollY;
    let frame = 0;

    const update = () => {
      frame = 0;
      const currentY = window.scrollY;
      const hasFocus = Boolean(headerRef.current?.contains(document.activeElement));
      const hasOpenMenu = Boolean(headerRef.current?.querySelector('details[open]')) || menuOpen;

      if (currentY < 80 || currentY < previousY - 8 || hasFocus || hasOpenMenu) {
        setHidden(false);
      } else if (currentY > previousY + 8) {
        setHidden(true);
      }

      previousY = currentY;
    };

    const onScroll = () => {
      if (!frame) frame = window.requestAnimationFrame(update);
    };

    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', onScroll);
      if (frame) window.cancelAnimationFrame(frame);
    };
  }, [menuOpen]);

  const groups: { label: string; links: NavigationLink[] }[] = [
    {
      label: t('gettingStarted'),
      links: [
        ...(!isProduction ? [
        { label: t('introduction'), href: `/${locale}/docs/getting-started/introduction` },
        { label: t('firstLaunch'), href: `/${locale}/docs/getting-started/first-launch` },
        ] : []),
        { label: t('convertFile'), href: `/${locale}/getting-started/convert-a-file` },
      ],
    },
    {
      label: t('product'),
      links: [
        { label: t('features'), href: `/${locale}#features` },
        { label: t('howItWorks'), href: `/${locale}#how-it-works` },
        { label: t('formats'), href: `/${locale}#formats` },
        { label: t('privacy'), href: `/${locale}#on-device` },
        { label: t('freePremium'), href: `/${locale}#free-vs-premium` },
        { label: t('faq'), href: `/${locale}#faq` },
      ],
    },
    {
      label: t('docs'),
      links: [
        ...(!isProduction ? [
        { label: t('overview'), href: `/${locale}/docs` },
        { label: t('convert'), href: `/${locale}/docs/convert/convert-a-file` },
        { label: t('formats'), href: `/${locale}/docs/formats/docx` },
        { label: t('limits'), href: `/${locale}/docs/limits/free-vs-premium` },
        { label: t('library'), href: `/${locale}/docs/library/history` },
        { label: t('troubleshooting'), href: `/${locale}/docs/help/troubleshooting` },
        ] : []),
        { label: t('changelog'), href: `/${locale}/changelog` },
      ],
    },
  ];

  return (
    <header className="site-header" data-hidden={hidden} ref={headerRef}>
      <div className="header-inner">
        <Link className="brand-link" href="/" aria-label="DoMark">
          <ThemeLogo />
        </Link>
        <nav className="desktop-navigation" aria-label={t('docs')}>
          {groups.map((group) => (
            <details
              className="nav-group"
              key={group.label}
              onMouseEnter={(event) => { event.currentTarget.open = true; }}
              onMouseLeave={(event) => { event.currentTarget.open = false; }}
              onFocus={(event) => { event.currentTarget.open = true; }}
              onBlur={(event) => {
                if (!event.currentTarget.contains(event.relatedTarget as Node | null)) event.currentTarget.open = false;
              }}
            >
              <summary>
                {group.label}
                <ChevronDown aria-hidden="true" size={16} />
              </summary>
              <div className="nav-popover">
                {group.links.map((link) => (
                  <a href={link.href} key={link.href}>{link.label}</a>
                ))}
              </div>
            </details>
          ))}
        </nav>
        <div className="header-controls">
          <PlayRating snapshot={null} label={t('rating')} />
          <LocaleSwitcher />
          <ThemeToggle />
          <button
            className="icon-control mobile-menu-button"
            type="button"
            aria-label={menuOpen ? t('closeMenu') : t('menu')}
            aria-expanded={menuOpen}
            onClick={() => setMenuOpen((open) => !open)}
          >
            {menuOpen ? <X aria-hidden="true" size={21} /> : <Menu aria-hidden="true" size={21} />}
          </button>
        </div>
      </div>
      {menuOpen && (
        <nav className="mobile-navigation" aria-label={t('menu')}>
          {groups.map((group) => (
            <details key={group.label}>
              <summary>{group.label}<ChevronDown aria-hidden="true" size={16} /></summary>
              {group.links.map((link) => (
                <a href={link.href} key={link.href} onClick={() => setMenuOpen(false)}>{link.label}</a>
              ))}
            </details>
          ))}
        </nav>
      )}
    </header>
  );
}
