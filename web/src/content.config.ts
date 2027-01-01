import { defineCollection } from 'astro:content';
import { glob } from 'astro/loaders';
import { z } from 'astro/zod';

const keepPath = ({ entry }: { entry: string }) => entry.replace(/\.md$/, '');

const docs = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/docs', generateId: keepPath }),
  schema: z.object({
    title: z.string(),
    description: z.string(),
    group: z.enum(['start', 'convert', 'formats', 'results', 'limits', 'settings', 'account']),
    order: z.number().int(),
  }),
});

const legal = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/legal', generateId: keepPath }),
  schema: z.object({ title: z.string(), description: z.string() }),
});

export const collections = { docs, legal };
