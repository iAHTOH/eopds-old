# Точка останова / шпаргалка (2026-11-29)

Срез состояния проекта для быстрого возврата контекста в новом чате.
Ветка — `dev`, версия — **0.67.2**, `schema_version` = **10**.

> Прочитай этот файл + [../README.md](../README.md) — этого достаточно, чтобы
> приступить к работе. Детали — на страницах `docs/go/*.md`.

## Стек и раскладка

- **Go-монолит** (`eopds-go`, модуль `github.com/iAHTOH/eopds/eopds-go`),
  stdlib-роутер (`http.ServeMux`, `net/http` 1.22-роутинг), `html/template`.
- Python/Django **удалён** (осталось только в истории git).
- Подкоманды: `eopds scan` (сканер), `eopds serve|admin` (сервер),
  `eopds version`.
- БД: PostgreSQL **и** SQLite через интерфейс `store.Store`; миграции в
  `internal/migrate/migrations/{pg,sqlite}/` (парами, одинаковый номер).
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
- Письма отправляются async; при расхождении `schema_version` `/api/health` = `degraded`.

## Быстрый старт (локально)

```bash
docker compose -f docker-compose.go.yml up -d --build eopds-go
curl -s http://127.0.0.1:8080/api/health     # status/schema_version/version
docker compose -f docker-compose.go.yml exec db-go sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

Тестовые учётки: `admin/password123` (root), `moderator/moderator123`,
`reader/reader123`.

## Текущая задача — личные сообщения (ЛС)

> Запрос пользователя (2026-11-29): «внедрить систему личных сообщений на портал».
> Ниже — предварительная фиксация замысла; ещё **не реализовано и не
> спроектировано окончательно**. При старте задачи согласовать требования и
> дописать план сюда.

Что уже есть под ЛС:
- Пользователи/роли/сессии, `currentUser(r)`, `baseData` (шапка с меню аккаунта
  `chrome.html`), `render`, `flash`/`takeFlash`, CSRF, i18n.
- Журнал событий `system_events` (можно логировать `dm.*`).

Открытые вопросы (согласовать до кода):
1. **Область**: 1-на-1 (личка) и/или группы? Только переписка или ещё уведомления?
2. **Доставка реального времени**: polling (просто, stdlib-дружелюбно) или SSE/WebSocket?
3. **Права**: писать всем или только «друзьям»/по заявке? Модерация/жалобы?
4. **Приватность**: видит ли админ содержимое? «Удалить у себя» для обеих сторон?
5. **Уведомления**: бейдж непрочитанных в шапке; письмо на e-mail при оффлайне? (есть SMTP)
6. **Где UI**: пункт меню «Сообщения» (`/messages`), страница диалога, кнопка «Написать» в профиле.

Черновик схемы (миграция 0011, pg + sqlite):
- `dm_conversations(id, created_at, last_message_at)` — диалог 1-на-1.
- `dm_participants(conversation_id, user_id, last_read_at, PRIMARY KEY(conversation_id, user_id))`.
- `dm_messages(id, conversation_id, sender_id, body TEXT, created_at, edited_at, deleted_at)`.
- Непрочитанные: `last_read_at` участника vs `max(created_at)` сообщений.
- Индексы: `(conversation_id, created_at)`, `(user_id)`.

Черновик маршрутов:
- `GET /messages` — список диалогов + превью.
- `GET /messages/{id}` — диалог (polling `?after=` для новых).
- `POST /messages/{id}` — отправить (CSRF).
- `POST /messages/{id}/read` — отметить прочитанным.
- `GET /messages/unread` — JSON-счётчик для бейджа в шапке.
- События журнала: `dm.send`, `dm.read`, `dm.conversation_new` (+ переводы `ev.dm.*`).

## Как начать новый чат

> «Продолжаем eopds. Прочитай `docs/go/checkpoint.md` и `docs/README.md`,
> кратко перескажи состояние. Задача: <…>»
