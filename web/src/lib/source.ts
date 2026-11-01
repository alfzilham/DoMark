import { loader } from 'fumadocs-core/source';
import { defineDocs } from 'fumadocs-mdx/macro';
import { pageSchema } from 'fumadocs-core/source/schema';
import { z } from 'zod';
import { docsI18n } from '@/lib/docs/i18n';

const docs = defineDocs({
  dir: 'content/docs',
  docs: {
    schema: pageSchema.extend({
      order: z.number().int().nonnegative(),
      status: z.enum(['planned', 'released']).default('planned'),
      since: z.string().optional(),
      verifiedAgainst: z.string().optional(),
    }).refine(
      (page) => page.status !== 'released' || Boolean(page.since && page.verifiedAgainst),
      { message: 'Released pages require since and verifiedAgainst.' },
    ),
  },
});

export const source = loader({
  baseUrl: '/docs',
  source: docs.toFumadocsSource(),
  i18n: docsI18n,
  plugins: [
    {
      name: 'released-docs-only-in-production',
      transformStorage({ storage }) {
        if (process.env.NODE_ENV !== 'production') return;

        for (const path of storage.getFiles()) {
          const file = storage.read(path);
          const data = file?.format === 'page'
            ? file.data as typeof file.data & { status?: string }
            : undefined;
          if (data && data.status !== 'released') {
            storage.delete(path);
          }
        }
      },
    },
  ],
});
