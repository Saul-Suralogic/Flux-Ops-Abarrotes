import pg from 'pg';
import { z } from 'zod';

const schema = z.object({
  DB_HOST: z.string().min(1),
  DB_PORT: z.coerce.number().int().min(1).max(65535).default(5432),
  DB_NAME: z.literal('flux_ops'),
  DB_USER: z.literal('flux_ops_app'),
  DB_PASSWORD: z.string().min(1),
  DB_SSL: z.enum(['true', 'false']).default('true'),
  DB_POOL_MAX: z.coerce.number().int().min(1).max(5).default(5),
});

export function createPool(input: NodeJS.ProcessEnv = process.env) {
  const parsed = schema.safeParse(input);
  if (!parsed.success) throw new Error('Invalid database configuration: ' + parsed.error.issues.map(i => i.path.join('.')).join(', '));
  const env = parsed.data;
  const pool = new pg.Pool({
    host: env.DB_HOST, port: env.DB_PORT, database: env.DB_NAME,
    user: env.DB_USER, password: env.DB_PASSWORD,
    ssl: env.DB_SSL === 'true' ? { rejectUnauthorized: true } : false,
    max: env.DB_POOL_MAX, connectionTimeoutMillis: 5000,
    idleTimeoutMillis: 30000, statement_timeout: 10000,
    application_name: 'flux-ops-api',
  });
  pool.on('error', () => console.error('Idle database connection failed'));
  return pool;
}
