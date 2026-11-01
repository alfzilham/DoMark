'use client';

import {
  ThemeToggler,
  type Resolved,
  type ThemeSelection,
} from '@animate-ui/react/primitives/effects/theme-toggler';
import { Monitor, Moon, Sun } from 'lucide-react';
import { useTheme } from 'next-themes';
import { useTranslations } from 'next-intl';

const nextTheme: Record<ThemeSelection, ThemeSelection> = {
  light: 'system',
  system: 'dark',
  dark: 'light',
};

const themeIcons = {
  light: Sun,
  system: Monitor,
  dark: Moon,
};

export function ThemeToggle() {
  const { theme, resolvedTheme, setTheme } = useTheme();
  const t = useTranslations('navigation');

  return (
    <ThemeToggler
      theme={(theme ?? 'system') as ThemeSelection}
      resolvedTheme={(resolvedTheme ?? 'light') as Resolved}
      setTheme={setTheme}
    >
      {({ effective, toggleTheme }) => {
        const Icon = themeIcons[effective];

        return (
          <button
            className="icon-control"
            type="button"
            aria-label={`${t('theme')}: ${t(`theme${effective[0].toUpperCase()}${effective.slice(1)}`)}. ${t('switchTheme', { theme: t(`theme${nextTheme[effective][0].toUpperCase()}${nextTheme[effective].slice(1)}`) })}`}
            onClick={() => toggleTheme(nextTheme[effective])}
          >
            <Icon aria-hidden="true" size={20} />
          </button>
        );
      }}
    </ThemeToggler>
  );
}
