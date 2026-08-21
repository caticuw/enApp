# Архитектура MVP (активная платформа: iPhone)

## Цель

Первый инкремент доказывает замкнутый учебный цикл: попытка пользователя → краткая коррекция → сохранение фразы/ошибки → повторение в новом контексте → evidence в progress. Активная платформа — только iPhone (iOS). Он не пытается реализовать P1/P2 (realtime voice, image OCR, экзаменационный режим, Android и внешние connectors). Реализации macOS, Windows и Web оставлены в дереве как архивный совместимый код и заморожены.

## Границы компонентов

```text
Flutter UI
  └─ AppController / repositories
      ├─ LocalStore (drafts, reviews, outbox)
      ├─ SecureTokenStore (только session tokens)
      └─ ApiClient
          └─ Learning BFF
              ├─ Auth / authorization
              ├─ Delta sync / idempotency
              ├─ Learning orchestrator
              └─ AI provider adapter
```

Domain-сущности клиента не содержат model-specific IDs. AI может предлагать объяснение, corrections и next task, но не меняет mastery напрямую. Review grade фиксирует явное действие пользователя, а SRS остаётся детерминированным и работает offline.

## Клиент

- Flutter 3.47, единая domain-логика с активным iOS-клиентом.
- На iPhone используется компактная `NavigationBar`; desktop-адаптеры не входят в текущую разработку.
- Локальная запись происходит до сетевого запроса. Неотправленные события имеют idempotency key.
- Токены отделены от учебного content и должны храниться через platform secure storage.
- Mock AI помечен как demo; продукт не маскирует его под production intelligence.

## Backend

Development API использует Node.js 24 и встроенный SQLite, поэтому не имеет runtime npm supply-chain. SQLite выбран только для воспроизводимого локального запуска. Production target — stateless API + PostgreSQL, managed encryption/backup, gateway rate limiting и object storage с signed URLs.

Access token короткоживущий и HMAC-signed; refresh token — случайный, хранится только как SHA-256 hash и ротируется. Пароль хешируется `scrypt`. Все content-объекты и sync events выбираются по authenticated `user_id`.

## AI contract

Ответ provider считается недоверенным вводом и проходит syntactic/semantic validation:

- максимум четыре corrections;
- закрытый список correction types;
- ограничение длины каждого поля и ответа в целом;
- stable schema version;
- user/imported content отправляется отдельным data field;
- external tools отключены;
- timeout 15 секунд; потеря ответа не удаляет локальный draft.

Production adapter должен дополнительно сохранять model/prompt/schema version рядом с learning event, выполнять golden-set regression и иметь kill switch/fallback.

## Sync

MVP использует append-only event log и курсор `sequence`. Повторная отправка безопасна благодаря `(user_id, idempotency_key)`. Editable draft conflict в следующем инкременте использует optimistic revision; delete распространяется tombstone-событием до физической очистки.

## Решения, требующие владельца

- бренд и bundle/application IDs;
- AI/STT/TTS provider, data processing terms и регион;
- Sign in with Apple и/или email verification/recovery;
- production hosting, PostgreSQL, object storage и backup expiry;
- страны первого запуска и privacy/legal тексты;
- лицензированный core content и human linguistic sign-off.
