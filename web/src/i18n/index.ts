import { en } from './en';
import { id } from './id';
import type { Dict } from './types';

export const locales = ['id', 'en'] as const;
export type Locale = (typeof locales)[number];
export const defaultLocale: Locale = 'id';
export const dictionaries: Record<Locale, Dict> = { id, en };

export const t = (lang: Locale): Dict => dictionaries[lang];
export const localePaths = () => locales.map((lang) => ({ params: { lang } }));

/** Site path for a locale. path('en', 'docs/pdf') -> '/en/docs/pdf/' */
export const path = (lang: Locale, p = ''): string => (p ? `/${lang}/${p}/` : `/${lang}/`);
