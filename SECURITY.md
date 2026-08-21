# Security policy

## Сообщить об уязвимости

Не создавайте публичный issue с токенами, пользовательскими текстами, аудио или персональными данными. До появления выделенного security-адреса сообщайте владельцу репозитория приватным каналом GitHub. Укажите затронутую версию, воспроизводимые шаги и влияние; используйте только синтетические данные.

## Поддерживаемая версия

До первого публичного релиза поддерживается только текущая ветка `main`. Проект считается development MVP и не предназначен для хранения production-данных.

## Обязательные правила

- Provider/API keys хранятся только в backend secret manager; секрет в client bundle считается скомпрометированным.
- Нельзя логировать learner answer, imported text, transcript, audio URL, refresh/access token или password.
- Любой доступ к объектам проверяется по authenticated user id.
- Production-трафик только через TLS; локальный HTTP разрешён лишь на loopback.
- Удаление аккаунта должно охватывать primary DB, object storage, search/index, backups по documented expiry и vendor tasks.
- Изменение AI model/prompt/schema требует eval, canary и rollback.

Подробные угрозы и controls описаны в [docs/security.md](docs/security.md).

