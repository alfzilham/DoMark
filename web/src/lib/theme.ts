/** Theme change with a swipe. No View Transitions API, no library. */
export type ThemeMode = 'light' | 'dark' | 'system';

// The page background of each theme (tokens.css), painted on the sweeping layer.
export const THEME_BG = { light: '#f3ebe0', dark: '#112e23' } as const;

export function resolveTheme(mode: ThemeMode, prefersDark: boolean): 'light' | 'dark' {
  return mode === 'system' ? (prefersDark ? 'dark' : 'light') : mode;
}

export function applyTheme(root: HTMLElement, mode: ThemeMode): void {
  if (mode === 'system') delete root.dataset.theme;
  else root.dataset.theme = mode;
}

export function swipeTheme(mode: ThemeMode, done: () => void = () => {}): void {
  const root = document.documentElement;
  const prefersDark = matchMedia('(prefers-color-scheme: dark)').matches;
  const next = resolveTheme(mode, prefersDark);
  const current = resolveTheme((root.dataset.theme as ThemeMode | undefined) ?? 'system', prefersDark);
  const swap = () => {
    applyTheme(root, mode);
    done();
  };
  const layer = document.createElement('div');
  if (next === current || matchMedia('(prefers-reduced-motion: reduce)').matches || !layer.animate) return swap();
  layer.setAttribute('aria-hidden', 'true');
  layer.className = 'theme-swipe';
  layer.style.background = THEME_BG[next];
  document.body.append(layer);
  const timing = { duration: 260, easing: 'ease-in-out', fill: 'forwards' as const };
  layer.animate([{ clipPath: 'inset(0 100% 0 0)' }, { clipPath: 'inset(0 0 0 0)' }], timing).finished.then(() => {
    swap();
    layer.animate([{ clipPath: 'inset(0 0 0 0)' }, { clipPath: 'inset(0 0 0 100%)' }], timing).finished.then(() => layer.remove());
  });
}
