/** Creates the tables in DATABASE_URL. Run once per database, and after schema changes. */
import { neonDb } from '../server/env.js';
import { migrate } from '../server/migrate.js';

const url = process.env.DATABASE_URL;
if (!url) throw new Error('DATABASE_URL is not set');
const db = neonDb(url);
await migrate(db, {
  database: db.auth,
  baseUrl: 'https://domark.xyz',
  secret: process.env.BETTER_AUTH_SECRET ?? 'migration-only-secret-not-used-for-tokens',
  sendCode: async () => {},
  beforeDelete: async () => {},
});
console.log('tables ready');
process.exit(0);
