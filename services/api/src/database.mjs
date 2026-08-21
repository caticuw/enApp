import { mkdirSync } from 'node:fs';
import { dirname } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { randomUUID } from 'node:crypto';

export function openDatabase(path) {
  mkdirSync(dirname(path), { recursive: true, mode: 0o700 });
  const db = new DatabaseSync(path);
  db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;');
  db.exec(`
    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      locale TEXT NOT NULL,
      timezone TEXT NOT NULL,
      goal TEXT NOT NULL,
      weekly_minutes INTEGER NOT NULL,
      adult_confirmed INTEGER NOT NULL CHECK (adult_confirmed = 1),
      created_at TEXT NOT NULL,
      deleted_at TEXT
    ) STRICT;
    CREATE TABLE IF NOT EXISTS refresh_sessions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      token_hash TEXT NOT NULL UNIQUE,
      expires_at TEXT NOT NULL,
      created_at TEXT NOT NULL,
      last_used_at TEXT NOT NULL,
      revoked_at TEXT
    ) STRICT;
    CREATE TABLE IF NOT EXISTS learning_events (
      sequence INTEGER PRIMARY KEY AUTOINCREMENT,
      event_id TEXT NOT NULL UNIQUE,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      entity_version INTEGER NOT NULL,
      operation TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      idempotency_key TEXT NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE(user_id, idempotency_key)
    ) STRICT;
    CREATE INDEX IF NOT EXISTS learning_events_user_sequence ON learning_events(user_id, sequence);
  `);
  return db;
}

export function publicUser(row) {
  return {
    id: row.id,
    email: row.email,
    locale: row.locale,
    timezone: row.timezone,
    goal: row.goal,
    weeklyMinutes: row.weekly_minutes,
    adultConfirmed: row.adult_confirmed === 1,
  };
}

export function insertUser(db, input, passwordRecord) {
  const now = new Date().toISOString();
  const row = {
    id: randomUUID(), email: input.email, password_hash: passwordRecord.hash,
    password_salt: passwordRecord.salt, locale: input.locale, timezone: input.timezone,
    goal: input.goal, weekly_minutes: input.weeklyMinutes, adult_confirmed: 1, created_at: now,
  };
  db.prepare(`INSERT INTO users (id,email,password_hash,password_salt,locale,timezone,goal,weekly_minutes,adult_confirmed,created_at)
              VALUES ($id,$email,$password_hash,$password_salt,$locale,$timezone,$goal,$weekly_minutes,$adult_confirmed,$created_at)`).run(row);
  return publicUser(row);
}

export function findActiveUserByEmail(db, email) {
  return db.prepare('SELECT * FROM users WHERE email = ? AND deleted_at IS NULL').get(email);
}

export function findActiveUserById(db, id) {
  return db.prepare('SELECT * FROM users WHERE id = ? AND deleted_at IS NULL').get(id);
}

export function createSession(db, { userId, tokenHash, expiresAt }) {
  const now = new Date().toISOString();
  const id = randomUUID();
  db.prepare(`INSERT INTO refresh_sessions (id,user_id,token_hash,expires_at,created_at,last_used_at)
              VALUES (?,?,?,?,?,?)`).run(id, userId, tokenHash, expiresAt, now, now);
  return id;
}

export function findSessionByRefreshHash(db, tokenHash) {
  return db.prepare(`SELECT s.*, u.deleted_at FROM refresh_sessions s JOIN users u ON u.id = s.user_id
                     WHERE s.token_hash = ? AND s.revoked_at IS NULL`).get(tokenHash);
}

export function isSessionActive(db, sessionId, userId) {
  const row = db.prepare(`SELECT 1 AS active FROM refresh_sessions
                          WHERE id = ? AND user_id = ? AND revoked_at IS NULL AND expires_at > ?`).get(sessionId, userId, new Date().toISOString());
  return row?.active === 1;
}

export function rotateSession(db, sessionId, tokenHash, expiresAt) {
  const result = db.prepare(`UPDATE refresh_sessions SET token_hash = ?, expires_at = ?, last_used_at = ?
                             WHERE id = ? AND revoked_at IS NULL`).run(tokenHash, expiresAt, new Date().toISOString(), sessionId);
  return result.changes === 1;
}

export function revokeSession(db, sessionId, userId) {
  db.prepare('UPDATE refresh_sessions SET revoked_at = ? WHERE id = ? AND user_id = ?').run(new Date().toISOString(), sessionId, userId);
}

export function insertEvents(db, userId, events) {
  const insert = db.prepare(`INSERT OR IGNORE INTO learning_events
    (event_id,user_id,entity_type,entity_id,entity_version,operation,payload_json,idempotency_key,created_at)
    VALUES (?,?,?,?,?,?,?,?,?)`);
  db.exec('BEGIN IMMEDIATE');
  try {
    const results = events.map((event) => {
      const result = insert.run(event.eventId, userId, event.entityType, event.entityId, event.entityVersion,
        event.operation, event.payloadJson, event.idempotencyKey, event.createdAt);
      return { eventId: event.eventId, accepted: result.changes === 1 };
    });
    db.exec('COMMIT');
    return results;
  } catch (error) {
    db.exec('ROLLBACK');
    throw error;
  }
}

export function getDelta(db, userId, after, limit = 200) {
  return db.prepare(`SELECT sequence,event_id,entity_type,entity_id,entity_version,operation,payload_json,created_at
                     FROM learning_events WHERE user_id = ? AND sequence > ? ORDER BY sequence ASC LIMIT ?`).all(userId, after, limit).map((row) => ({
    sequence: row.sequence,
    eventId: row.event_id,
    entityType: row.entity_type,
    entityId: row.entity_id,
    entityVersion: row.entity_version,
    operation: row.operation,
    payload: JSON.parse(row.payload_json),
    createdAt: row.created_at,
  }));
}

export function deleteAccount(db, userId) {
  db.exec('BEGIN IMMEDIATE');
  try {
    db.prepare('DELETE FROM learning_events WHERE user_id = ?').run(userId);
    db.prepare('DELETE FROM refresh_sessions WHERE user_id = ?').run(userId);
    db.prepare(`UPDATE users SET email = ?, password_hash = '', password_salt = '', goal = '', deleted_at = ? WHERE id = ?`)
      .run(`deleted-${userId}@invalid.local`, new Date().toISOString(), userId);
    db.exec('COMMIT');
  } catch (error) {
    db.exec('ROLLBACK');
    throw error;
  }
}
