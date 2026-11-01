'use client';

import { lazy, Suspense, useEffect, useState } from 'react';
import { useTranslations } from 'next-intl';
import { ThemeLogo } from '@/components/theme-logo';

const ParticleText = lazy(() => import('./particle-text'));

export function SplashScreen() {
  const t = useTranslations('landing');
  const [visible, setVisible] = useState(true);
  const [animate, setAnimate] = useState(false);
  const [closing, setClosing] = useState(false);

  useEffect(() => {
    const initialPath = document.documentElement.dataset.initialPath;
    if (initialPath !== window.location.pathname) {
      setVisible(false);
      return;
    }
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const saveData = 'connection' in navigator && Boolean((navigator as Navigator & { connection?: { saveData?: boolean } }).connection?.saveData);
    if (reducedMotion || saveData) {
      setVisible(false);
      return;
    }
    setAnimate(true);
    const timer = window.setTimeout(() => {
      setClosing(true);
      window.setTimeout(() => setVisible(false), 300);
    }, 1050);
    return () => window.clearTimeout(timer);
  }, []);

  if (!visible) return null;
  return (
    <div className="splash-overlay" data-closing={closing} aria-label="DoMark splash screen">
      <ThemeLogo className="splash-wordmark" />
      {animate && <Suspense fallback={null}><ParticleText /></Suspense>}
      <button className="splash-skip" type="button" onClick={() => { setClosing(true); window.setTimeout(() => setVisible(false), 300); }}>{t('skipSplash')}</button>
    </div>
  );
}
