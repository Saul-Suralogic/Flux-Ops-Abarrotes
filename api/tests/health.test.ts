import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { createApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';

test('HTTP health and unknown route', async () => {
  const server = createApp().listen(0, '127.0.0.1');
  try {
    await once(server, 'listening');
    const address = server.address();
    assert.ok(address && typeof address !== 'string');
    const base = `http://127.0.0.1:${address.port}`;
    const health = await fetch(base + '/health');
    assert.equal(health.status, 200);
    assert.deepEqual(await health.json(), { status: 'ok', service: 'flux-ops-api' });
    assert.equal(health.headers.get('x-powered-by'), null);
    const missing = await fetch(base + '/missing');
    assert.equal(missing.status, 404);
    assert.deepEqual(await missing.json(), { error: 'NOT_FOUND' });
  } finally {
    await new Promise<void>((resolve, reject) => server.close(err => err ? reject(err) : resolve()));
  }
});
test('environment defaults and invalid port', () => {
  assert.equal(loadEnv({}).PORT, 3001);
  assert.throws(() => loadEnv({ PORT: 'invalid' }));
});
