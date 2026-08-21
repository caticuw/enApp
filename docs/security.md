# Threat model и security controls

## Активы

Credentials/session tokens, цели, learning history, пользовательские тексты, transcript, аудио, ошибки, vocabulary, progress и purchase entitlement. Аудио и свободный текст считаются sensitive; account/progress — personal; latency/version/event category — product/operational.

## Trust boundaries

1. Устройство и локальное хранилище.
2. TLS boundary/API gateway.
3. Learning BFF и primary database.
4. AI/speech provider.
5. Analytics, crash reporting и support tools.

## Основные угрозы

| Угроза | Prevention | Detection | Recovery |
|---|---|---|---|
| Кража provider key | Только secret manager/backend; нет ключа в bundle/log/CI artifact | Secret scanning, anomaly/cost alerts | Revoke/rotate, server kill switch |
| Account takeover | scrypt password, короткий access token, rotating refresh, rate limit; MFA для admin | Login/session anomalies | Device/session revoke, recovery flow |
| Broken object authorization | Все queries scoped authenticated `user_id`; отдельный admin plane | Cross-account contract tests | Revoke deployment, audit affected IDs |
| Prompt injection | Learner/imported text — data field; external tools=false; strict output schema | Golden injection suite, validation metrics | Reject response, scripted/local fallback |
| Утечка content в telemetry | Allowlist event properties; запрет payload/transcript/audio URL | Automated log/event inspection | Stop pipeline, delete copies, incident review |
| Replay/double sync | Idempotency key, unique event ID, short token | Duplicate/conflict metrics | Return prior result, reconcile append-only events |
| Deletion не сработала | Deletion receipt, vendor/object/index coverage, backup expiry | Observable deletion jobs and test account audit | Retry/escalate, notify by incident policy |
| Supply-chain compromise | Минимум runtime deps, lockfiles, dependency review, SBOM | CI audit and provenance review | Pin/rollback/rotate secrets |
| Stolen device | Platform secure storage, protected local files, no lock-screen sensitive widget | Session/device list | Revoke device; remote account deletion |

## Release blockers

- secret or sensitive payload in client/log/analytics;
- silent data loss or sync conflict;
- false-success account/content deletion;
- inaccessible delete/consent/core practice flow;
- AI response bypasses schema validation;
- speech/AI produces unsupported accent/proficiency score;
- production starts with mock token secret or non-TLS provider URL.

## Incident runbooks required before public beta

Provider key leak, analytics payload leak, object-storage exposure, deletion backlog, AI safety regression, database corruption and account-abuse spike. Каждый runbook должен содержать owner, containment, evidence preservation без raw content, rotation/rollback и notification decision.

