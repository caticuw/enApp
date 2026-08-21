import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createApiServer } from '../src/server.mjs';

async function fixture(t) {
  const directory = mkdtempSync(join(tmpdir(), 'enapp-api-test-'));
  const config = {
    environment: 'test', isProduction: false, host: '127.0.0.1', port: 0,
    databasePath: join(directory, 'test.sqlite'), tokenSecret: 'test-secret-that-is-longer-than-thirty-two-characters',
    allowedOrigins: [], aiProvider: 'mock', accessTokenSeconds: 900, refreshTokenSeconds: 3600,
    requestBodyBytes: 65_536,
  };
  const server = createApiServer({ config });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const request = (path, options = {}) => fetch(`${base}${path}`, {
    ...options,
    headers: { 'content-type': 'application/json', ...(options.headers ?? {}) },
  });
  return { request };
}

async function register(request, email = 'learner@example.com') {
  const response = await request('/v1/auth/register', {
    method: 'POST',
    body: JSON.stringify({ email, password: 'correct-horse-42', adultConfirmed: true, goal: 'travel', weeklyMinutes: 70 }),
  });
  assert.equal(response.status, 201);
  return response.json();
}

test('registration enforces adult-only and password policy', async (t) => {
  const { request } = await fixture(t);
  const response = await request('/v1/auth/register', {
    method: 'POST',
    body: JSON.stringify({ email: 'a@example.com', password: 'short', adultConfirmed: false }),
  });
  assert.equal(response.status, 422);
  const body = await response.json();
  assert.ok(['invalid_field', 'weak_password', 'adult_only'].includes(body.error.code));
});

test('authenticated tutor response is schema constrained and correction limited', async (t) => {
  const { request } = await fixture(t);
  const auth = await register(request);
  const response = await request('/v1/tutor/turn', {
    method: 'POST',
    headers: { authorization: `Bearer ${auth.accessToken}` },
    body: JSON.stringify({ mode: 'correct', text: 'I am agree because it depend from the weather.' }),
  });
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.schemaVersion, 1);
  assert.ok(body.corrections.length <= 4);
  assert.equal(body.naturalVersion, 'I agree because it depend on the weather.');
});

test('sync is idempotent and isolated per account', async (t) => {
  const { request } = await fixture(t);
  const first = await register(request, 'first@example.com');
  const second = await register(request, 'second@example.com');
  const event = {
    eventId: 'event-0001', entityType: 'vocabulary', entityId: 'vocab-0001', entityVersion: 1,
    operation: 'upsert', payload: { phrase: 'figure out' }, idempotencyKey: 'idem-0001', createdAt: new Date().toISOString(),
  };
  const send = () => request('/v1/sync/events', {
    method: 'POST', headers: { authorization: `Bearer ${first.accessToken}` }, body: JSON.stringify({ events: [event] }),
  });
  assert.equal((await (await send()).json()).results[0].accepted, true);
  assert.equal((await (await send()).json()).results[0].accepted, false);
  const own = await (await request('/v1/sync/delta?after=0', { headers: { authorization: `Bearer ${first.accessToken}` } })).json();
  const other = await (await request('/v1/sync/delta?after=0', { headers: { authorization: `Bearer ${second.accessToken}` } })).json();
  assert.equal(own.events.length, 1);
  assert.equal(other.events.length, 0);
});

test('account deletion removes content and invalidates access', async (t) => {
  const { request } = await fixture(t);
  const auth = await register(request);
  const deletion = await request('/v1/account', { method: 'DELETE', headers: { authorization: `Bearer ${auth.accessToken}` } });
  assert.equal(deletion.status, 200);
  const after = await request('/v1/sync/delta?after=0', { headers: { authorization: `Bearer ${auth.accessToken}` } });
  assert.equal(after.status, 401);
});
