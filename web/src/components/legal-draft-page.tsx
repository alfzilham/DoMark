import { getTranslations } from 'next-intl/server';

export async function LegalDraftPage({ kind }: { kind: 'privacy' | 'terms' }) {
  const t = await getTranslations('legal');
  return (
    <article className="page-width content-page legal-draft">
      <p className="eyebrow">{t('draft')}</p>
      <h1>{t(kind)}</h1>
      <p>{t('reviewNotice')}</p>
      <a href="mailto:alfizilham@gmail.com">alfizilham@gmail.com</a>
    </article>
  );
}
