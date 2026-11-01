import { getTranslations } from 'next-intl/server';
import type { ComponentType } from 'react';

type LegalFrontmatter = {
  title: string;
  version: string;
  effectiveDate: string;
};

type LegalDraftPageProps = {
  frontmatter: LegalFrontmatter;
  Content: ComponentType;
};

export async function LegalDraftPage({
  frontmatter,
  Content,
}: LegalDraftPageProps) {
  const t = await getTranslations('legal');
  return (
    <article className="page-width content-page legal-page">
      <aside className="legal-draft-banner" role="note">
        <p className="eyebrow">{t('draft')}</p>
        <p>{t('draftNotice')}</p>
      </aside>

      <header className="content-page-heading legal-page-heading">
        <h1>{frontmatter.title}</h1>
      </header>

      <dl className="legal-metadata">
        <div>
          <dt>{t('version')}</dt>
          <dd>{frontmatter.version}</dd>
        </div>
        <div>
          <dt>{t('effectiveDate')}</dt>
          <dd>{frontmatter.effectiveDate}</dd>
        </div>
      </dl>

      <div className="legal-content">
        <Content />
      </div>
    </article>
  );
}
