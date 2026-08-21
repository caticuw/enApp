import { randomBytes } from 'node:crypto';
import { resolve } from 'node:path';

function integer(name, value, fallback, minimum, maximum) {
  const parsed = value === undefined || value === '' ? fallback : Number(value);
  if (!Number.isInteger(parsed) || parsed < minimum || parsed > maximum) {
    throw new Error(`${name} must be an integer between ${minimum} and ${maximum}`);
  }
  return parsed;
}

function origins(value) {
  if (!value) return [];
  return value.split(',').map((item) => item.trim()).filter(Boolean).map((origin) => {
    const parsed = new URL(origin);
    if (parsed.protocol !== 'https:' && parsed.hostname !== 'localhost') {
      throw new Error('ENAPP_ALLOWED_ORIGINS must contain HTTPS origins');
    }
    return parsed.origin;
  });
}

export function loadConfig(env = process.env) {
  const environment = env.NODE_ENV ?? 'development';
  const isProduction = environment === 'production';
  let tokenSecret = env.ENAPP_TOKEN_SECRET;
  if (!tokenSecret && !isProduction) tokenSecret = randomBytes(48).toString('base64url');
  if (!tokenSecret || tokenSecret.length < 32) {
    throw new Error('ENAPP_TOKEN_SECRET must contain at least 32 characters');
  }

  const aiProvider = env.ENAPP_AI_PROVIDER ?? 'mock';
  if (!['mock', 'http'].includes(aiProvider)) {
    throw new Error('ENAPP_AI_PROVIDER must be mock or http');
  }
  if (aiProvider === 'http') {
    if (!env.ENAPP_AI_BASE_URL || !env.ENAPP_AI_API_KEY) {
      throw new Error('HTTP AI provider requires ENAPP_AI_BASE_URL and ENAPP_AI_API_KEY');
    }
    const aiUrl = new URL(env.ENAPP_AI_BASE_URL);
    if (isProduction && aiUrl.protocol !== 'https:') {
      throw new Error('Production AI provider URL must use HTTPS');
    }
  }

  return Object.freeze({
    environment,
    isProduction,
    host: env.ENAPP_HOST ?? '127.0.0.1',
    port: integer('ENAPP_PORT', env.ENAPP_PORT, 8080, 0, 65535),
    databasePath: resolve(env.ENAPP_DATABASE_PATH ?? './data/enapp.sqlite'),
    tokenSecret,
    allowedOrigins: origins(env.ENAPP_ALLOWED_ORIGINS),
    aiProvider,
    aiBaseUrl: env.ENAPP_AI_BASE_URL,
    aiApiKey: env.ENAPP_AI_API_KEY,
    accessTokenSeconds: integer('ENAPP_ACCESS_TOKEN_SECONDS', env.ENAPP_ACCESS_TOKEN_SECONDS, 900, 60, 3600),
    refreshTokenSeconds: integer('ENAPP_REFRESH_TOKEN_SECONDS', env.ENAPP_REFRESH_TOKEN_SECONDS, 2_592_000, 3600, 7_776_000),
    requestBodyBytes: integer('ENAPP_REQUEST_BODY_BYTES', env.ENAPP_REQUEST_BODY_BYTES, 65_536, 1024, 1_048_576),
  });
}

