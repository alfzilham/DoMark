'use client';

import { useEffect, useRef } from 'react';

const GLYPHS = ' .,:;+=xX0S8#@';
const COLORS = ['#2563eb', '#60a5fa', '#a5d8ff', '#f6f8ff'];

export default function GradientAscii() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const hostRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    const host = hostRef.current;
    if (typeof IntersectionObserver === 'undefined' || typeof ResizeObserver === 'undefined') return;
    const context = canvas?.getContext('2d', { alpha: false });
    if (!canvas || !host || !context) return;

    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const saveData = 'connection' in navigator && Boolean((navigator as Navigator & { connection?: { saveData?: boolean } }).connection?.saveData);
    const staticMode = reducedMotion || saveData;
    let visible = false;
    let pageVisible = document.visibilityState === 'visible';
    let frame = 0;
    let lastDraw = 0;
    let elapsed = 0;
    let width = 0;
    let height = 0;

    const resize = () => {
      const rect = host.getBoundingClientRect();
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      width = Math.max(1, Math.floor(rect.width * dpr));
      height = Math.max(1, Math.floor(rect.height * dpr));
      canvas.width = width;
      canvas.height = height;
      canvas.style.width = `${rect.width}px`;
      canvas.style.height = `${rect.height}px`;
      context.font = `${Math.max(11, Math.floor((window.innerWidth < 700 ? 12 : 15) * dpr))}px monospace`;
      context.textBaseline = 'top';
      draw(elapsed);
    };

    const draw = (time: number) => {
      if (!width || !height) return;
      context.fillStyle = '#0b1220';
      context.fillRect(0, 0, width, height);
      const cellWidth = Math.max(8, Math.floor((window.innerWidth < 700 ? 13 : 17) * (window.devicePixelRatio || 1)));
      const cellHeight = Math.max(12, Math.floor(cellWidth * 1.5));
      const columns = Math.ceil(width / cellWidth);
      const rows = Math.ceil(height / cellHeight);
      for (let row = 0; row < rows; row++) {
        for (let column = 0; column < columns; column++) {
          const x = (column / Math.max(1, columns - 1)) * 2 - 1;
          const y = (row / Math.max(1, rows - 1)) * 2 - 1;
          const ridge = Math.sin(x * 3.1 + time * 0.00035) * 0.13 + Math.cos(x * 1.7) * 0.16;
          const glow = Math.max(0, 1 - Math.abs(y - ridge) * 1.55) * (0.65 + Math.sin(time * 0.0002 + x * 4) * 0.12);
          if (glow < 0.08 || ((row * 19 + column * 7) % 13) / 13 > glow) continue;
          const glyphIndex = Math.min(GLYPHS.length - 1, Math.floor(glow * (GLYPHS.length - 1)));
          const colorIndex = Math.min(COLORS.length - 1, Math.floor(glow * COLORS.length));
          context.globalAlpha = 0.35 + glow * 0.65;
          context.fillStyle = COLORS[colorIndex];
          context.fillText(GLYPHS[glyphIndex], column * cellWidth, row * cellHeight);
        }
      }
      context.globalAlpha = 1;
    };

    const tick = (now: number) => {
      frame = 0;
      if (!visible || !pageVisible || staticMode || now - lastDraw < 1000 / 24) return;
      elapsed = now;
      lastDraw = now;
      draw(elapsed);
      frame = window.requestAnimationFrame(tick);
    };
    const start = () => { if (!frame && visible && pageVisible && !staticMode) frame = window.requestAnimationFrame(tick); };
    const observer = new IntersectionObserver(([entry]) => {
      visible = Boolean(entry?.isIntersecting);
      if (visible) start(); else if (frame) { window.cancelAnimationFrame(frame); frame = 0; }
    }, { rootMargin: '120px' });
    const onVisibilityChange = () => {
      pageVisible = document.visibilityState === 'visible';
      if (pageVisible) start(); else if (frame) { window.cancelAnimationFrame(frame); frame = 0; }
    };
    const resizeObserver = new ResizeObserver(resize);
    observer.observe(host);
    resizeObserver.observe(host);
    document.addEventListener('visibilitychange', onVisibilityChange);
    resize();
    return () => {
      observer.disconnect();
      resizeObserver.disconnect();
      document.removeEventListener('visibilitychange', onVisibilityChange);
      if (frame) window.cancelAnimationFrame(frame);
    };
  }, []);

  return <div className="gradient-ascii-canvas" ref={hostRef} aria-hidden="true"><canvas ref={canvasRef} /></div>;
}
