'use client';

import { useEffect, useRef } from 'react';

export default function ParticleText() {
  const canvasRef = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    const context = canvas?.getContext('2d');
    if (!canvas || !context) return;
    const width = 700;
    const height = 220;
    const ratio = Math.min(window.devicePixelRatio || 1, 1.5);
    canvas.width = width * ratio;
    canvas.height = height * ratio;
    context.scale(ratio, ratio);

    const mask = document.createElement('canvas');
    mask.width = width;
    mask.height = height;
    const maskContext = mask.getContext('2d');
    if (!maskContext) return;
    maskContext.fillStyle = '#fff';
    maskContext.font = '700 112px Manrope, sans-serif';
    maskContext.textAlign = 'center';
    maskContext.textBaseline = 'middle';
    maskContext.fillText('DoMark', width / 2, height / 2);
    const pixels = maskContext.getImageData(0, 0, width, height).data;
    const targets: { x: number; y: number }[] = [];
    for (let y = 18; y < height - 18; y += 5) {
      for (let x = 18; x < width - 18; x += 5) {
        if (pixels[(y * width + x) * 4 + 3] > 80) targets.push({ x, y });
      }
    }
    const sources = targets.map(() => ({ x: Math.random() * width, y: Math.random() * height }));
    const startedAt = performance.now();
    let frame = 0;
    const draw = (now: number) => {
      const progress = Math.min(1, (now - startedAt) / 650);
      const eased = 1 - (1 - progress) ** 3;
      context.clearRect(0, 0, width, height);
      context.fillStyle = '#60a5fa';
      targets.forEach((target, index) => {
        const source = sources[index];
        const x = source.x + (target.x - source.x) * eased;
        const y = source.y + (target.y - source.y) * eased;
        context.globalAlpha = 0.25 + eased * 0.75;
        context.fillRect(x, y, 2.2, 2.2);
      });
      context.globalAlpha = 1;
      if (progress < 1) frame = window.requestAnimationFrame(draw);
    };
    frame = window.requestAnimationFrame(draw);
    return () => window.cancelAnimationFrame(frame);
  }, []);

  return <canvas className="particle-text-canvas" ref={canvasRef} aria-hidden="true" />;
}
