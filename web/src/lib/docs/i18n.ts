import { defineI18n } from 'fumadocs-core/i18n';
import { uiTranslations } from 'fumadocs-ui/i18n';

export const docsI18n = defineI18n({
  defaultLanguage: 'id',
  languages: ['id', 'en'],
  hideLocale: 'never',
  fallbackLanguage: null,
});

export const docsTranslations = docsI18n
  .translations()
  .extend(uiTranslations())
  .add({
    id: { displayName: 'Bahasa Indonesia' },
    en: { displayName: 'English' },
  });
