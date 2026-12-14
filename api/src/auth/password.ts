import argon2 from 'argon2';

const options = { type: argon2.argon2id, memoryCost: 65536, timeCost: 3, parallelism: 1, hashLength: 32 };
function acceptable(password: string): boolean {
  return typeof password === 'string' && Buffer.byteLength(password, 'utf8') <= 1024;
}
export async function hashPassword(password: string): Promise<string> {
  if (!acceptable(password) || [...password].length < 12) throw new Error('Invalid password length');
  return argon2.hash(password, options);
}
export async function verifyPassword(password: string, hash: string): Promise<boolean> {
  if (!acceptable(password) || !hash.startsWith('$argon2id$')) return false;
  try { return await argon2.verify(hash, password); }
  catch { return false; }
}
