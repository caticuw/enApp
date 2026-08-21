import { createServer } from 'node:http';
import { randomUUID } from 'node:crypto';
import { loadConfig } from './config.mjs';
import { ContractError, parseLogin, parseRefresh, parseRegister, parseSyncEvents, parseTutorTurn } from './contracts.mjs';
import { createAccessToken, createRefreshToken, hashPassword, hashToken, verifyAccessToken, verifyPassword } from './auth.mjs';
import {
  createSession, deleteAccount, findActiveUserByEmail, findActiveUserById, findSessionByRefreshHash,
  getDelta, insertEvents, insertUser, isSessionActive, openDatabase, publicUser, revokeSession, rotateSession,
} from './database.mjs';
import { createProvider } from './providers.mjs';

function json(response, status, payload, requestId, extraHeaders = {}) {
  const body = JSON.stringify(payload);
  response.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': Buffer.byteLength(body),
    'cache-control': 'no-store',
    'x-content-type-options': 'nosniff',
    'x-frame-options': 'DENY',
    'referrer-policy': 'no-referrer',
    'permissions-policy': 'camera=(), microphone=(), geolocation=()',
    'content-security-policy': "default-src 'none'; frame-ancestors 'none'",
    'x-request-id': requestId,
    ...extraHeaders,
  });
  response.end(body);
}

async function readJson(request, maximumBytes) {
  const contentType = request.headers['content-type'] ?? '';
  if (!contentType.toLowerCase().startsWith('application/json')) throw new ContractError('unsupported_media_type', 'Content-Type must be application/json');
  const declared = Number(request.headers['content-length'] ?? 0);
  if (declared > maximumBytes) throw new ContractError('payload_too_large', 'Request body is too large');
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > maximumBytes) throw new ContractError('payload_too_large', 'Request body is too large');
    chunks.push(chunk);
  }
  try { return JSON.parse(Buffer.concat(chunks).toString('utf8')); } catch {
    throw new ContractError('invalid_json', 'Request body must contain valid JSON');
  }
}

function createRateLimiter() {
  const buckets = new Map();
  return function allow(key, maximum, windowMs) {
    const now = Date.now();
    const current = buckets.get(key);
    if (!current || current.resetAt <= now) {
      buckets.set(key, { count: 1, resetAt: now + windowMs });
      return true;
    }
    current.count += 1;
    return current.count <= maximum;
  };
}

function sessionResponse(db, config, user, refreshToken, sessionId) {
  return {
    user,
    accessToken: createAccessToken({ userId: user.id, sessionId, secret: config.tokenSecret, seconds: config.accessTokenSeconds }),
    refreshToken,
    expiresIn: config.accessTokenSeconds,
  };
}

function bearer(request) {
  const value = request.headers.authorization;
  if (typeof value !== 'string' || !value.startsWith('Bearer ')) return null;
  return value.slice(7);
}

function routePath(request) {
  return new URL(request.url, 'http://localhost').pathname;
}

export function createApiServer(options = {}) {
  const config = options.config ?? loadConfig();
  const db = openDatabase(config.databasePath);
  const provider = options.provider ?? createProvider(config);
  const allow = createRateLimiter();

  const server = createServer(async (request, response) => {
    const requestId = randomUUID();
    const path = routePath(request);
    const origin = request.headers.origin;
    const corsHeaders = origin && config.allowedOrigins.includes(origin)
      ? { 'access-control-allow-origin': origin, vary: 'Origin' }
      : {};
    if (origin && !config.allowedOrigins.includes(origin)) {
      return json(response, 403, { error: { code: 'origin_denied', message: 'Origin is not allowed' } }, requestId);
    }
    if (request.method === 'OPTIONS') {
      response.writeHead(204, {
        ...corsHeaders,
        'access-control-allow-methods': 'GET,POST,DELETE,OPTIONS',
        'access-control-allow-headers': 'authorization,content-type,idempotency-key',
        'access-control-max-age': '600',
      });
      return response.end();
    }

    const address = request.socket.remoteAddress ?? 'unknown';
    const authRoute = path.startsWith('/v1/auth/');
    if (!allow(`${address}:${authRoute ? 'auth' : 'general'}`, authRoute ? 20 : 180, 60_000)) {
      return json(response, 429, { error: { code: 'rate_limited', message: 'Too many requests' } }, requestId, { ...corsHeaders, 'retry-after': '60' });
    }

    try {
      if (request.method === 'GET' && path === '/health') {
        return json(response, 200, { status: 'ok', service: 'enapp-api', aiProvider: provider.name }, requestId, corsHeaders);
      }

      if (request.method === 'POST' && path === '/v1/auth/register') {
        const input = parseRegister(await readJson(request, config.requestBodyBytes));
        const password = await hashPassword(input.password);
        let user;
        try { user = insertUser(db, input, password); } catch (error) {
          if (String(error.message).includes('UNIQUE')) throw new ContractError('email_in_use', 'An account with this email already exists');
          throw error;
        }
        const refreshToken = createRefreshToken();
        const expiresAt = new Date(Date.now() + config.refreshTokenSeconds * 1000).toISOString();
        const sessionId = createSession(db, { userId: user.id, tokenHash: hashToken(refreshToken), expiresAt });
        return json(response, 201, sessionResponse(db, config, user, refreshToken, sessionId), requestId, corsHeaders);
      }

      if (request.method === 'POST' && path === '/v1/auth/login') {
        const input = parseLogin(await readJson(request, config.requestBodyBytes));
        const row = findActiveUserByEmail(db, input.email);
        const valid = row ? await verifyPassword(input.password, row.password_salt, row.password_hash) : false;
        if (!valid) throw new ContractError('invalid_credentials', 'Email or password is incorrect');
        const user = publicUser(row);
        const refreshToken = createRefreshToken();
        const expiresAt = new Date(Date.now() + config.refreshTokenSeconds * 1000).toISOString();
        const sessionId = createSession(db, { userId: user.id, tokenHash: hashToken(refreshToken), expiresAt });
        return json(response, 200, sessionResponse(db, config, user, refreshToken, sessionId), requestId, corsHeaders);
      }

      if (request.method === 'POST' && path === '/v1/auth/refresh') {
        const input = parseRefresh(await readJson(request, config.requestBodyBytes));
        const session = findSessionByRefreshHash(db, hashToken(input.refreshToken));
        if (!session || session.deleted_at || Date.parse(session.expires_at) <= Date.now()) throw new ContractError('invalid_session', 'Session has expired');
        const userRow = findActiveUserById(db, session.user_id);
        if (!userRow) throw new ContractError('invalid_session', 'Session has expired');
        const nextRefreshToken = createRefreshToken();
        const expiresAt = new Date(Date.now() + config.refreshTokenSeconds * 1000).toISOString();
        if (!rotateSession(db, session.id, hashToken(nextRefreshToken), expiresAt)) throw new ContractError('invalid_session', 'Session has expired');
        return json(response, 200, sessionResponse(db, config, publicUser(userRow), nextRefreshToken, session.id), requestId, corsHeaders);
      }

      const token = verifyAccessToken(bearer(request), config.tokenSecret);
      if (!token || !isSessionActive(db, token.sid, token.sub)) throw new ContractError('unauthorized', 'Authentication is required');
      const user = findActiveUserById(db, token.sub);
      if (!user) throw new ContractError('unauthorized', 'Authentication is required');

      if (request.method === 'POST' && path === '/v1/auth/logout') {
        revokeSession(db, token.sid, token.sub);
        return json(response, 200, { status: 'signed_out' }, requestId, corsHeaders);
      }

      if (request.method === 'POST' && (path === '/v1/tutor/turn' || path === '/v1/writing/analyze')) {
        const input = parseTutorTurn(await readJson(request, config.requestBodyBytes));
        if (path === '/v1/writing/analyze') input.mode = 'writing';
        const result = await provider.tutor(input);
        return json(response, 200, { ...result, provider: { name: provider.name, modelVersion: 'server-configured' } }, requestId, corsHeaders);
      }

      if (request.method === 'POST' && path === '/v1/sync/events') {
        const events = parseSyncEvents(await readJson(request, config.requestBodyBytes));
        const results = insertEvents(db, token.sub, events);
        return json(response, 200, { results }, requestId, corsHeaders);
      }

      if (request.method === 'GET' && path === '/v1/sync/delta') {
        const url = new URL(request.url, 'http://localhost');
        const after = Number(url.searchParams.get('after') ?? 0);
        if (!Number.isSafeInteger(after) || after < 0) throw new ContractError('invalid_field', 'after must be a non-negative integer');
        const events = getDelta(db, token.sub, after);
        return json(response, 200, { events, cursor: events.at(-1)?.sequence ?? after }, requestId, corsHeaders);
      }

      if (request.method === 'GET' && path === '/v1/account/export') {
        const events = getDelta(db, token.sub, 0, 10_000);
        return json(response, 200, { exportedAt: new Date().toISOString(), user: publicUser(user), events }, requestId, {
          ...corsHeaders,
          'content-disposition': 'attachment; filename="english-tutor-export.json"',
        });
      }

      if (request.method === 'DELETE' && path === '/v1/account') {
        deleteAccount(db, token.sub);
        return json(response, 200, { status: 'deleted', receipt: requestId }, requestId, corsHeaders);
      }

      return json(response, 404, { error: { code: 'not_found', message: 'Route not found' } }, requestId, corsHeaders);
    } catch (error) {
      const known = error instanceof ContractError;
      const status = error.code === 'unauthorized' ? 401
        : error.code === 'unsupported_media_type' ? 415
          : error.code === 'payload_too_large' ? 413
            : error.code === 'email_in_use' ? 409
              : error.code?.startsWith('ai_') || error.code === 'invalid_ai_response' ? 503
                : known ? 422 : 500;
      if (!known) console.error(JSON.stringify({ level: 'error', requestId, category: 'unhandled', route: path }));
      return json(response, status, {
        error: { code: known ? error.code : 'internal_error', message: known ? error.message : 'Unexpected server error', ...(known && error.details ? { details: error.details } : {}) },
      }, requestId, corsHeaders);
    }
  });

  server.on('close', () => db.close());
  return server;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const config = loadConfig();
  const server = createApiServer({ config });
  server.listen(config.port, config.host, () => {
    console.log(JSON.stringify({ level: 'info', event: 'server_started', host: config.host, port: config.port, environment: config.environment }));
  });
}

