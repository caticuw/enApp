const MODES = new Set(['explain', 'correct', 'practice', 'challenge', 'writing']);
const CORRECTION_TYPES = new Set(['grammar', 'lexical', 'naturalness', 'meaning', 'pronunciation']);
const ENTITY_TYPES = new Set([
  'goal', 'session', 'vocabulary', 'review_event', 'error_pattern',
  'writing_document', 'reader_document', 'progress_event', 'device_state',
]);
const OPERATIONS = new Set(['upsert', 'append', 'delete']);

export class ContractError extends Error {
  constructor(code, message, details = undefined) {
    super(message);
    this.name = 'ContractError';
    this.code = code;
    this.details = details;
  }
}

function object(value, field = 'body') {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    throw new ContractError('invalid_request', `${field} must be an object`);
  }
  return value;
}

function string(value, field, { min = 0, max = 10_000 } = {}) {
  if (typeof value !== 'string') throw new ContractError('invalid_field', `${field} must be a string`);
  const normalized = value.trim();
  if (normalized.length < min || normalized.length > max) {
    throw new ContractError('invalid_field', `${field} must be ${min}-${max} characters`);
  }
  return normalized;
}

function optionalString(value, field, options) {
  return value === undefined || value === null ? undefined : string(value, field, options);
}

function exactKeys(value, allowed, field = 'body') {
  for (const key of Object.keys(value)) {
    if (!allowed.has(key)) throw new ContractError('unknown_field', `${field}.${key} is not allowed`);
  }
}

export function parseRegister(value) {
  const body = object(value);
  exactKeys(body, new Set(['email', 'password', 'adultConfirmed', 'locale', 'timezone', 'goal', 'weeklyMinutes']));
  const email = string(body.email, 'email', { min: 3, max: 254 }).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ContractError('invalid_email', 'Enter a valid email address');
  const password = string(body.password, 'password', { min: 12, max: 128 });
  if (!/[a-z]/i.test(password) || !/\d/.test(password)) {
    throw new ContractError('weak_password', 'Password must include letters and a number');
  }
  if (body.adultConfirmed !== true) throw new ContractError('adult_only', 'The MVP is available only to users aged 18 or over');
  const weeklyMinutes = body.weeklyMinutes ?? 70;
  if (!Number.isInteger(weeklyMinutes) || weeklyMinutes < 10 || weeklyMinutes > 840) {
    throw new ContractError('invalid_field', 'weeklyMinutes must be between 10 and 840');
  }
  return {
    email,
    password,
    adultConfirmed: true,
    locale: optionalString(body.locale, 'locale', { min: 2, max: 20 }) ?? 'ru',
    timezone: optionalString(body.timezone, 'timezone', { min: 1, max: 64 }) ?? 'UTC',
    goal: optionalString(body.goal, 'goal', { min: 2, max: 80 }) ?? 'everyday',
    weeklyMinutes,
  };
}

export function parseLogin(value) {
  const body = object(value);
  exactKeys(body, new Set(['email', 'password']));
  return {
    email: string(body.email, 'email', { min: 3, max: 254 }).toLowerCase(),
    password: string(body.password, 'password', { min: 1, max: 128 }),
  };
}

export function parseRefresh(value) {
  const body = object(value);
  exactKeys(body, new Set(['refreshToken']));
  return { refreshToken: string(body.refreshToken, 'refreshToken', { min: 40, max: 512 }) };
}

export function parseTutorTurn(value) {
  const body = object(value);
  exactKeys(body, new Set(['text', 'mode', 'recentContext', 'locale']));
  const mode = body.mode ?? 'practice';
  if (!MODES.has(mode)) throw new ContractError('invalid_field', 'Unsupported tutor mode');
  const recentContext = body.recentContext ?? [];
  if (!Array.isArray(recentContext) || recentContext.length > 6) {
    throw new ContractError('invalid_field', 'recentContext must contain at most 6 messages');
  }
  return {
    text: string(body.text, 'text', { min: 1, max: mode === 'writing' ? 12_000 : 4_000 }),
    mode,
    locale: optionalString(body.locale, 'locale', { min: 2, max: 20 }) ?? 'ru',
    recentContext: recentContext.map((item, index) => {
      const message = object(item, `recentContext[${index}]`);
      exactKeys(message, new Set(['role', 'text']), `recentContext[${index}]`);
      if (!['user', 'assistant'].includes(message.role)) throw new ContractError('invalid_field', 'Invalid context role');
      return { role: message.role, text: string(message.text, `recentContext[${index}].text`, { min: 1, max: 1_500 }) };
    }),
  };
}

export function validateTutorResponse(value) {
  const body = object(value, 'providerResponse');
  const corrections = body.corrections ?? [];
  if (!Array.isArray(corrections) || corrections.length > 4) throw new ContractError('invalid_ai_response', 'Invalid corrections');
  const response = {
    schemaVersion: 1,
    answer: string(body.answer, 'answer', { min: 1, max: 6_000 }),
    corrections: corrections.map((item, index) => {
      const correction = object(item, `corrections[${index}]`);
      const type = string(correction.type, `corrections[${index}].type`, { min: 1, max: 32 }).toLowerCase();
      if (!CORRECTION_TYPES.has(type)) throw new ContractError('invalid_ai_response', 'Invalid correction type');
      return {
        type,
        original: string(correction.original, 'original', { min: 1, max: 500 }),
        replacement: string(correction.replacement, 'replacement', { min: 1, max: 500 }),
        explanation: string(correction.explanation, 'explanation', { min: 1, max: 1_000 }),
      };
    }),
    naturalVersion: optionalString(body.naturalVersion, 'naturalVersion', { min: 1, max: 6_000 }) ?? null,
    meaningIssue: optionalString(body.meaningIssue, 'meaningIssue', { min: 1, max: 1_000 }) ?? null,
    newPhrases: Array.isArray(body.newPhrases)
      ? body.newPhrases.slice(0, 5).map((item, index) => string(item, `newPhrases[${index}]`, { min: 1, max: 160 }))
      : [],
    errorTags: Array.isArray(body.errorTags)
      ? body.errorTags.slice(0, 4).map((item, index) => string(item, `errorTags[${index}]`, { min: 1, max: 80 }))
      : [],
    nextTask: optionalString(body.nextTask, 'nextTask', { min: 1, max: 500 }) ?? null,
    difficultyDelta: [-1, 0, 1].includes(body.difficultyDelta) ? body.difficultyDelta : 0,
    safetyFlags: Array.isArray(body.safetyFlags)
      ? body.safetyFlags.slice(0, 5).map((item, index) => string(item, `safetyFlags[${index}]`, { min: 1, max: 80 }))
      : [],
  };
  return response;
}

export function parseSyncEvents(value) {
  const body = object(value);
  exactKeys(body, new Set(['events']));
  if (!Array.isArray(body.events) || body.events.length < 1 || body.events.length > 100) {
    throw new ContractError('invalid_field', 'events must contain 1-100 items');
  }
  return body.events.map((item, index) => {
    const event = object(item, `events[${index}]`);
    exactKeys(event, new Set(['eventId', 'entityType', 'entityId', 'entityVersion', 'operation', 'payload', 'idempotencyKey', 'createdAt']), `events[${index}]`);
    if (!ENTITY_TYPES.has(event.entityType)) throw new ContractError('invalid_field', 'Unsupported entityType');
    if (!OPERATIONS.has(event.operation)) throw new ContractError('invalid_field', 'Unsupported operation');
    if (!Number.isInteger(event.entityVersion) || event.entityVersion < 1) throw new ContractError('invalid_field', 'entityVersion must be positive');
    object(event.payload, `events[${index}].payload`);
    const payloadJson = JSON.stringify(event.payload);
    if (Buffer.byteLength(payloadJson) > 32_768) throw new ContractError('payload_too_large', 'Event payload is too large');
    const createdAt = string(event.createdAt, 'createdAt', { min: 20, max: 40 });
    if (!Number.isFinite(Date.parse(createdAt))) throw new ContractError('invalid_field', 'createdAt must be ISO-8601');
    return {
      eventId: string(event.eventId, 'eventId', { min: 8, max: 80 }),
      entityType: event.entityType,
      entityId: string(event.entityId, 'entityId', { min: 8, max: 80 }),
      entityVersion: event.entityVersion,
      operation: event.operation,
      payloadJson,
      idempotencyKey: string(event.idempotencyKey, 'idempotencyKey', { min: 8, max: 120 }),
      createdAt: new Date(createdAt).toISOString(),
    };
  });
}

