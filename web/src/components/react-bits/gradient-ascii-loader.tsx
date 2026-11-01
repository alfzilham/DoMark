'use client';

import { lazy, Suspense, useEffect, useRef, useState } from 'react';

const GradientAscii = lazy(() => import('./gradient-ascii'));

export function GradientAsciiLoader({ className = '' }: { className?: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const [load, setLoad] = useState(false);

  useEffect(() => {
    const host = ref.current;
    if (!host) return;
    if (typeof IntersectionObserver === 'undefined') return;
    const observer = new IntersectionObserver(([entry]) => {
      if (entry?.isIntersecting) {
        setLoad(true);
        observer.disconnect();
      }
    }, { rootMargin: '120px' });
    observer.observe(host);
    return () => observer.disconnect();
  }, []);

  return (
    <div className={`gradient-ascii-host ${className}`} ref={ref} aria-hidden="true">
      <div className="gradient-ascii-fallback" />
      {load && <Suspense fallback={null}><GradientAscii /></Suspense>}
    </div>
  );
}
