import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { Pool } from 'pg';
import { withTenantTransaction } from '../src/database/context.js';

const context = { negocioId: '10000000-0000-4000-8000-000000000001', usuarioId: '10000000-0000-4000-8000-000000000002' };
function fake(db = 'flux_ops') {
  const calls: string[] = [];
  const client = {
    async query(sql: string, params?: string[]) {
      calls.push(sql);
      if (sql.includes('set_config')) assert.deepEqual(params, [context.negocioId, context.usuarioId]);
      return { rows: [{ db, role: 'flux_ops_app' }] };
    },
    release(discard: boolean) { calls.push('release:' + discard); },
  };
  return { calls, pool: { async connect() { calls.push('connect'); return client; } } as unknown as Pool };
}
test('tenant transaction commits and releases', async () => {
  const { pool, calls } = fake();
  assert.equal(await withTenantTransaction(pool, context, async db => { await db.query('SELECT 1'); return 42; }), 42);
  assert.deepEqual(calls.map(s => s.includes('current_database') ? 'identity' : s.includes('set_config') ? 'context' : s), ['connect','BEGIN','identity','context','SELECT 1','COMMIT','release:false']);
});
test('wrong database prevents work and rolls back', async () => {
  const { pool, calls } = fake('other');
  await assert.rejects(withTenantTransaction(pool, context, async () => assert.fail('unexpected work')), /Unexpected database identity/);
  assert.deepEqual(calls.slice(-2), ['ROLLBACK','release:true']);
});
test('work failure rolls back', async () => {
  const { pool, calls } = fake();
  await assert.rejects(withTenantTransaction(pool, context, async () => { throw new Error('failure'); }), /failure/);
  assert.deepEqual(calls.slice(-2), ['ROLLBACK','release:true']);
});
test('invalid identity never acquires connection', async () => {
  const { pool, calls } = fake();
  await assert.rejects(withTenantTransaction(pool, { ...context, negocioId: 'invalid' }, async () => {}));
  assert.deepEqual(calls, []);
});
