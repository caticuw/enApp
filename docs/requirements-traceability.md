# Трассировка требований (активная платформа: iPhone)

Статусы: `MVP` — реализуется в текущем вертикальном срезе; `contract` — архитектура/API готовы, production-инфраструктура ещё не подключена; `paused` — работа по платформе остановлена; `P1/P2` — сознательно вне первого среза; `gate` — обязательная проверка перед публичным запуском.

Решение по scope: активной релизной целью остаётся только iPhone/iOS. macOS, Windows и Web заморожены; общий код и каталоги платформ сохранены, чтобы не терять задел и не смешивать архив с активной разработкой.

| Requirement | Status | Evidence |
|---|---|---|
| Account + cross-device sync (AC-01) | contract | Auth, rotating sessions, `/v1/sync/events`, `/v1/sync/delta`, object isolation tests |
| Corrected + natural + explanations (AC-02) | MVP | Tutor/Writing UI, strict tutor response contract, mock/provider adapter |
| Saved phrase enters review queue (AC-03) | MVP | Local vocabulary + deterministic review schedule |
| Repeated error creates drill (AC-04) | MVP | Error counter and target task in local controller |
| Turn-based voice + retry (AC-05) | contract | UI/privacy boundary; provider and retention decision required |
| Input survives network loss (AC-06) | MVP | Local draft/outbox before remote call |
| Continue across devices (AC-07) | contract | Session entity + delta sync; production backend not deployed |
| No live teachers/schools (AC-08) | MVP | No marketplace, booking or human-review flows |
| Provider replacement without client release (AC-09) | MVP | Server-side `mock/http` provider abstraction and normalized schema |
| Account/content deletion (AC-10) | MVP/contract | Local clear + authenticated server deletion receipt; vendor/backups gate |
| Main local screens open ≤1 sec (NFR-01) | gate | Flutter performance test/profile required on supported devices |
| Idempotent sync/review (NFR-02/03) | MVP | Local-first events + unique idempotency constraint and tests |
| Graceful offline mode (NFR-04/05) | MVP | Local content, cards, drafts and fallback tutor copy |
| Accessibility (NFR-06) | MVP/gate | Semantic labels/responsive UI; device VoiceOver/keyboard QA required |
| Privacy-safe telemetry (NFR-08) | MVP | No analytics SDK; payload-free server logs; data map |
| AI schema validation (NFR-09) | MVP | Closed enums, size limits, maximum 4 corrections, invalid response rejection |
| Provider abstraction (NFR-10) | MVP | Provider configured only on backend |
| Image Reader | P1 | Not in first slice |
| Realtime voice/pronunciation drill | P1 | Not in first slice |
| Academic/exam mode | P1 | Not in first slice; no official-score claim |
| Android/shadowing/external connectors | P2 | Not in first slice |
