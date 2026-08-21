# English Tutor

Безопасный offline-first MVP персонального тренажёра английского. Текущий активный scope — только iPhone (iOS). macOS, Windows и Web заморожены и сохранены в репозитории как архивный задел; новые изменения для них не планируются. Проект следует двум продуктовым документам в репозитории: учебный цикл начинается с самостоятельной попытки, AI-обратная связь ограничена несколькими важными исправлениями, а прогресс измеряется активным использованием языка и отсроченным воспроизведением, а не streak или количеством сообщений.

## Что входит в первый инкремент

- Flutter-клиент для iPhone с компактной навигацией;
- onboarding 18+ с целью и недельной нагрузкой;
- Home, текстовый Tutor, Writing Coach, Reader, Vocabulary review, Error Memory, Progress и privacy controls;
- локальное сохранение черновиков и очереди учебных событий;
- серверный API без client-side AI-секретов: email auth, короткий access token, rotating refresh token, object-level isolation, идемпотентная delta-sync и удаление аккаунта;
- сменный AI provider и строгая проверка структурированного ответа;
- безопасный mock-provider для разработки без передачи текста третьей стороне.

Voice и облачная синхронизация включаются только после настройки production-провайдера, TLS, retention policy и защищённого хранилища. Локальная текстовая практика остаётся доступной без них.

## Структура

```text
apps/client/       Flutter-клиент
services/api/      Node.js API и development SQLite store
docs/              Архитектура, threat model, data map и трассировка требований
```

Текущее решение по платформам зафиксировано в [docs/scope.md](docs/scope.md). Для активной разработки используются `apps/client/ios` и общий Dart-код; каталоги `macos`, `windows` и `web` не являются релизными целями.

## Локальный запуск API

Нужен Node.js 24+.

```bash
cd services/api
cp .env.example .env
ENAPP_TOKEN_SECRET='replace-with-at-least-32-random-characters' node src/server.mjs
```

По умолчанию сервер слушает только `127.0.0.1:8080` и использует mock AI. Для production он требует внешний TLS termination, managed PostgreSQL/backup strategy, secret manager, rate limiting на gateway, email verification/recovery и наблюдаемую deletion pipeline.

## Проверки

```bash
cd services/api && node --test
cd apps/client && flutter analyze && flutter test
```

Проверки клиента выполняются для iPhone/iOS. Сборки и ручное тестирование macOS, Windows и Web остановлены.

## Production-конфигурация AI

Клиент никогда не получает provider key. Серверный adapter включается только переменными окружения:

```bash
ENAPP_AI_PROVIDER=http
ENAPP_AI_BASE_URL=https://your-provider-gateway.example/v1/tutor
ENAPP_AI_API_KEY=stored-in-a-secret-manager
```

Provider должен вернуть контракт `schemaVersion: 1`; неизвестные или слишком большие поля отклоняются. Imported/user text передаётся как `learnerContent`, внешние tools отключены.

## Важные границы

- Продукт — тренажёр для взрослых, а не официальный тест CEFR и не терапевт.
- Speech transcript/confidence не превращается в «процент акцента».
- Полный пользовательский текст, transcript и аудио запрещены в telemetry и технических логах.
- Публичный релиз невозможен до privacy/legal review, App Store disclosures, human AI eval, accessibility QA и проверки deletion/export на production-инфраструктуре.

Подробнее: [архитектура](docs/architecture.md), [threat model](docs/security.md), [карта данных](docs/data-map.md), [трассировка требований](docs/requirements-traceability.md).
