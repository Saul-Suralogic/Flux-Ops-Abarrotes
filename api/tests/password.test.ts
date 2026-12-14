import { test } from 'node:test';
import assert from 'node:assert/strict';
import { hashPassword, verifyPassword } from '../src/auth/password.js';

test('Argon2id hashes verify correct passwords and reject wrong ones', async () => {
  const password = 'Synthetic-test-password-123';
  const hash = await hashPassword(password);
  assert.match(hash, /^\$argon2id\$/);
  assert.equal(await verifyPassword(password, hash), true);
  assert.equal(await verifyPassword('wrong-password', hash), false);
});
test('random salts produce distinct hashes', async () => {
  const password = 'Synthetic-test-password-456';
  assert.notEqual(await hashPassword(password), await hashPassword(password));
});
test('new passwords enforce length limits', async () => {
  await assert.rejects(hashPassword('short'));
  await assert.rejects(hashPassword('a'.repeat(1025)));
});
test('placeholder and malformed hashes fail closed', async () => {
  assert.equal(await verifyPassword('anything', 'PENDIENTE_CONFIGURACION'), false);
  assert.equal(await verifyPassword('anything', '$argon2id$invalid'), false);
});
