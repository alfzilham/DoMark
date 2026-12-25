/** Postgres access shared by production (Neon) and tests (PGlite). */
export type Query = <T = Record<string, unknown>>(sql: string, params?: unknown[]) => Promise<T[]>;

export interface Db {
  query: Query;
  /** What Better Auth takes as its `database` option. */
  auth: unknown;
}
