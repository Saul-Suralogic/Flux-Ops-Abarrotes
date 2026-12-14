import type { Pool, PoolClient } from 'pg';
import { z } from 'zod';

type Queryable = Pick<PoolClient, 'query'>;
export async function assertDatabaseIdentity(db: Queryable): Promise<void> {
  const result = await db.query('SELECT current_database() AS db, current_user AS role');
  if (result.rows[0]?.db !== 'flux_ops' || result.rows[0]?.role !== 'flux_ops_app') {
    throw new Error('Unexpected database identity');
  }
}

const contextSchema = z.object({ negocioId: z.uuid(), usuarioId: z.uuid() });

// Only call with identity established by trusted authentication, never raw request data.
export async function withTenantTransaction<T>(
  pool: Pool,
  context: { negocioId: string; usuarioId: string },
  work: (db: Queryable) => Promise<T>,
): Promise<T> {
  const identity = contextSchema.parse(context);
  const client = await pool.connect();
  let discard = false;
  try {
    await client.query('BEGIN');
    await assertDatabaseIdentity(client);
    await client.query("SELECT set_config('app.negocio_id', $1, true), set_config('app.usuario_id', $2, true)", [identity.negocioId, identity.usuarioId]);
    const result = await work({ query: client.query.bind(client) });
    await client.query('COMMIT');
    return result;
  } catch (error) {
    discard = true;
    try { await client.query('ROLLBACK'); } catch { /* discard connection */ }
    throw error;
  } finally {
    client.release(discard);
  }
}
