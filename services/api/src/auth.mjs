import { createHash, createHmac, randomBytes, scrypt as scryptCallback, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';

const scrypt = promisify(scryptCallback);

export async function hashPassword(password, salt = randomBytes(16).toString('base64url')) {
  const derived = await scrypt(password, salt, 64, { N: 16_384, r: 8, p: 1, maxmem: 64 * 1024 * 1024 });
  return { salt, hash: Buffer.from(derived).toString('base64url') };
}

export async function verifyPassword(password, salt, expected) {
  const actual = await hashPassword(password, salt);
  const left = Buffer.from(actual.hash, 'base64url');
  const right = Buffer.from(expected, 'base64url');
  return left.length === right.length && timingSafeEqual(left, right);
}

function sign(payload, secret) {
  const encoded = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const signature = createHmac('sha256', secret).update(encoded).digest('base64url');
  return `${encoded}.${signature}`;
}

export function createAccessToken({ userId, sessionId, secret, seconds }) {
  const now = Math.floor(Date.now() / 1000);
  return sign({ sub: userId, sid: sessionId, typ: 'access', iat: now, exp: now + seconds }, secret);
}

export function verifyAccessToken(token, secret) {
  if (typeof token !== 'string' || token.length > 2_048) return null;
  const [encoded, signature, extra] = token.split('.');
  if (!encoded || !signature || extra) return null;
  const expected = createHmac('sha256', secret).update(encoded).digest();
  const actual = Buffer.from(signature, 'base64url');
  if (expected.length !== actual.length || !timingSafeEqual(expected, actual)) return null;
  try {
    const payload = JSON.parse(Buffer.from(encoded, 'base64url').toString('utf8'));
    const now = Math.floor(Date.now() / 1000);
    if (payload.typ !== 'access' || typeof payload.sub !== 'string' || typeof payload.sid !== 'string' || payload.exp <= now) return null;
    return payload;
  } catch {
    return null;
  }
}

export function createRefreshToken() {
  return randomBytes(48).toString('base64url');
}

export function hashToken(token) {
  return createHash('sha256').update(token).digest('base64url');
}

