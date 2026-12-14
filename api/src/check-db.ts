import 'dotenv/config';
import { createPool } from './config/database.js';

async function main() {
  const pool = createPool();
  try {
    const result = await pool.query('SELECT current_database() AS db, current_user AS role');
    const row = result.rows[0];
    if (row?.db !== 'flux_ops' || row?.role !== 'flux_ops_app') throw new Error('Unexpected database identity');
    console.log('PostgreSQL OK:', row.db, row.role);
  } finally {
    await pool.end();
  }
}
main().catch((error: unknown) => {
  const code = typeof error === 'object' && error !== null && 'code' in error ? String(error.code) : 'UNKNOWN';
  console.error('Database check failed:', code);
  process.exitCode = 1;
});
