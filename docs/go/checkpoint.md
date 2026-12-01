# Точка останова / шпаргалка (2026-11-29)

Срез состояния проекта для быстрого возврата контекста в новом чате.
Ветка — `dev`, версия — **0.68.3**, `schema_version` = **12**.

> Прочитай этот файл + [../README.md](../README.md) — этого достаточно, чтобы
> приступить к работе. Детали — на страницах `docs/go/*.md`.

## Стек и раскладка

- **Go-монолит** (`eopds-go`, модуль `github.com/iAHTOH/eopds/eopds-go`),
  stdlib-роутер (`http.ServeMux`, `net/http` 1.22-роутинг), `html/template`.
- Python/Django **удалён** (осталось только в истории git).
- Подкоманды: `eopds scan` (сканер), `eopds serve|admin` (сервер),
  `eopds version`.
- БД: PostgreSQL **и** SQLite через интерфейс `store.Store`; миграции в
  `internal/migrate/migrations/{pg,sqlite}/`. Схема **схлопнута** в единый
  `0001_baseline.sql` (обе СУБД): он вмещает итог бывших миграций 1..11
  (`schema_version = 11`). Будущие изменения — новые файлы `0002_*.sql` и т.д.
- Встраивание: `go:embed` (шаблоны `internal/admin/templates/*.html`,
  статика `internal/admin/static/`, `internal/i18n/translations.json`).

### Внутренние пакеты (`eopds-go/internal/`)

| Пакет | Назначение |
|---|---|
| `admin` | HTTP-сервер: все маршруты (`server.go`), хендлеры, шаблоны, статика, middleware (auth, CSRF, роли) |
| `auth` | пароли (hash/verify), сессии/cookie |
| `store` | интерфейс `Store` + реализации PG/SQLite, все запросы |
| `migrate` | версии схемы и миграции (pg/sqlite) |
| `config` | ENV + `config.json` |
| `mail` | письма (go-mail): шаблоны ru/en (`templates.go`), отправка async |
| `emailcheck` | синтаксис + DNS (MX→A) с кэшем |
| `i18n` | `translations.json` (плоский, `en`/`ru`, одинаковый набор ключей — тест проверяет) |
| `opds` | OPDS 1.2 (Atom) и 2.0 (JSON) |
| `fb2`, `fb2render`, `epub` | разбор FB2 → HTML, конвертер EPUB 2/3/kepub |
| `scansvc`, `walk`, `charset`, `meta` | сканер: обход, кодировки, метаданные |
| `emit`, `logx`, `version` | события в БД, логирование, версия (ldflags) |

### Ключевые файлы админки

- `internal/admin/server.go` — регистрация маршрутов (`mux.HandleFunc`) и
  middleware-обёртки: `requireAuth`, `optionalAuth`, `requireAuthOPDS`,
  `publicForm`, `requireRole`, `requireMinRole`.
- `internal/admin/base.go`/`helpers.go` — `baseData`, `resolveLangFor`,
  `langForMail`, `resolveThemeFor`, `currentUser`.
- `internal/admin/csrf.go` — double-submit cookie `eopds_csrf` + `{{csrfField}}`.
- Профиль: `profile.go`, `profile_helpers.go` (`flash`/`takeFlash`, cookie тем/языка).
- Почта/подтверждение: `reset.go`, `verify.go`, `mail_*.go`, `maintenance.go`.
- Рейтинги/отзывы: `reviews.go`; популярность — `popular.go`; дашборд — `dashboard.go`.
- Роли: `admin` (root), `moderator`, `reader`; `rank()`/`requireRole`.
- Шаблоны: `chrome.html` (шапка + меню аккаунта), `layout.html`, `settings*.html`,
  `profile.html`, `verify.html`, `library_*.html`, `reader.html`.

## Состояние (что уже есть)

- Сканер с фоновым прогрессом, инкрементальный скан (`scan_files`).
- Веб-библиотека `/library/*`, публичная для гостей; читалка FB2
  (`/library/book/{id}/read|html|progress`); полка `/library/shelf`.
- **OPDS** `/opds*` (только авторизованным), `?fmt=epub|epub3|epub2|kepub` в download.
- Рейтинги + отзывы; «Скачено: N» = уникальные читатели (`downloads`).
- **Почта (SMTP)**: `/settings?sec=mail` (admin), журнал отправок, проверка MX.
- **Сброс пароля** `/reset` → письмо → `/reset/confirm` (TTL 1 ч).
- **Подтверждение адреса e-mail**: письмо содержит **и ссылку** `/verify?token=`,
  **и 6-значный код**; ввод кода — `POST /settings/profile/verify/code`; поле
  «Код из письма» в профиле показывается только при действующем код-токене
  (`EmailCodePending`). После подтверждения оба токена гасятся.
  Токены: `email_tokens.kind` ∈ `reset_password` | `verify_email` | `verify_email_code`.
- **Язык письма = язык интерфейса**: `langForMail`
  (pref_lang → ?lang → cookie → Accept-Language → en).
- CSRF на всех POST-формах; журнал «Сообщения системы» (`/dashboard`, `system_events`).
- Профиль: аватар, имя, предпочтения (язык/тема/шрифт).

## Недавно сделано (v0.67.x)

- v0.67.0: 6-значный код подтверждения (миграция `0010_verify_code.sql`,
  схема 10, расширен CHECK на `email_tokens.kind`; `kind=verify_email_code`).
- v0.67.1: язык письма по языку интерфейса (`langForMail`); поле кода в
  профиле только по факту отправки письма.
- v0.67.2: после любого подтверждения гасятся оба токена (ссылка + код);
  `TestEmailVerificationByCode` проверяет, что ссылка после кода → `400`.
- v0.67.3: **личные сообщения** (`/messages*`) и подписки на уведомления
  (миграция `0011_dm_subscriptions.sql`, схема 11). Бейдж непрочитанных,
  «живой» опрос `/messages/{id}/poll`, письма о ЛС с задержкой 3 мин (одно на
  диалог), сводка новинок по подписке. См. [messages.md](messages.md).
- **Управление пользователями** (миграция `0002_user_management.sql`,
  схема 12): раздел «Настройки → Пользователи» — создание с генерацией пароля,
  смена роли, вкл/выкл, сброс пароля, удаление; регистрация по приглашению
  (`/invite`); флаг `users.must_change_password` (принудительная смена при
  входе). Права: модератор управляет только читателями, роли/удаление — admin.
  См. [users.md](users.md).

## Решения пользователя (не забывать)

- Принцип: «в БД не хранить секреты» — только хеши (SHA-256) токенов.
- Популярность = уникальные читатели; одна строка на (книга, пользователь).
- Docker: shell оставляем (дебаг), версии фиксируем (не `latest`).
- Коммиты — Conventional + русский (`feat(mail): …`, `docs: …`).
- Документация — часть Definition of Done в том же коммите.
- Не делать массовые `DELETE` без фильтра (был инцидент с `system_events`).

## Правила и грабли

- Новая функция/API/конфиг → страница в `docs/` + строка в `docs/README.md`.
- Версия — SemVer, источник `VERSION` → ldflags `internal/version`.
  Схема меняется → новая миграция (pg+sqlite) + `schema_version` +1.
- Перед коммитом: `gofmt -l`, `go build ./...`, `go test -count=1 ./...`.
- Письма отправляются async; `/api/health` отдаёт фактический `schema_version` (миграция применяется при старте, ручной шаг не нужен).

## Быстрый старт (локально)

```bash
docker compose -f docker-compose.go.yml up -d --build eopds-go
curl -s http://127.0.0.1:8080/api/health     # status/schema_version/version
docker compose -f docker-compose.go.yml exec db-go sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

Тестовые учётки: `admin/password123` (root), `moderator/moderator123`,
`reader/reader123`.

## Личные сообщения (v0.67.3) — сделано

Запрос пользователя (2026-11-29): «внедрить систему личных сообщений на портал».
Реализовано в v0.67.3, подробности — [messages.md](messages.md).

- **Модель**: `dm_conversations` (+`kind` direct/group — группа зарезервирована),
  `dm_participants` (`last_read_at`, `hidden_at`, `mute_email`),
  `dm_messages` (soft delete), `dm_notifications` (очередь писем),
  `user_subscriptions` (подписка `new_books`).
- **UI** (`internal/admin/messages.go`, шаблоны `messages.html`,
  `message_thread.html`): `/messages`, `/messages/new`, `/messages/{id}`,
  `/send`, `/read`, `/hide`, `/mute`, `/poll`. Пункт меню «Сообщения» +
  бейдж непрочитанных (`DMUnreadCount`).
- **Реальное время**: polling (`/poll?after=<id>` → JSON), без WebSocket.
- **Письма**: `handleMessageSend` планирует `DMAddNotification` (задержка
  `dmNotifyDelay` = 3 мин), фон `sendDMNotifications` в `maintenanceLoop`
  отправляет одно письмо на диалог, только если есть непрочитанные.
- **Подписка на новинки**: галочка в профиле, `sendNewBooksDigest`
  (интервал/окно — настройки `subscriptions.new_books_*`).
- **Грабли (важно)**: в SQLite время — `TEXT 'YYYY-MM-DD HH:MM:SS.mmm'`
  (`strftime %f`); сравнения — через `julianday` (`dmMSExpr`). Позиционные
  `?` в склеенных JOIN-подзапросах SQLite связываются не по порядку — такие
  запросы собираются с литералами (`DMDueNotifications`).
- **Тесты**: `internal/store/dm_test.go` (хранилище),
  `internal/admin/messages_test.go` (HTTP-сценарий).

## Как начать новый чат

> «Продолжаем eopds. Прочитай `docs/go/checkpoint.md` и `docs/README.md`,
> кратко перескажи состояние. Задача: <…>»
