# Точка останова / шпаргалка (2026-12-02)

Срез состояния проекта для быстрого возврата контекста в новом чате.
Ветка — `dev`, версия — **0.69.0**, `schema_version` = **12**.

> Прочитай этот файл + [../README.md](../README.md) — этого достаточно, чтобы
> приступить к работе. Детали — на страницах `docs/go/*.md`.
>
> **Разработка переносится в контейнер на NAS** — см. раздел
> «Dev-среда на NAS (переезд)» ниже и [dev-on-nas.md](dev-on-nas.md).

## Что сделано в этой сессии (0.68.6 → 0.69.0)

Реализовано **самообновление** (этап 2 — включая Docker OTA из UI):

- `internal/version` — модель релиза, `GetRelease`, SemVer-сравнение.
- `internal/upgrader` — скачивание ассета, проверка `checksums.txt` (SHA-256),
  распаковка, подмена бинарника через `minio/selfupdate`.
- `go-selfupdater` `v0.1.0` (`github.com/iAHTOH/go-selfupdater`): проверка
  релизов GitHub, хуки (`OnUpdateAvailable`, `BeforeRestart`), фоновый цикл,
  кэш статуса.
- **Docker OTA** (`internal/admin/update_docker.go`): helper-контейнер через
  Docker API (stdlib-клиент, без docker CLI внутри eopds), `compose pull` +
  `up -d --no-deps`, протокол `.ota-status` (`prepared/done/failed`).
- API: `GET /api/admin/update`, `POST /api/admin/update/check`,
  `POST /api/admin/update/apply`; страница «Настройки → Обновления».
- ENV: `EOPDS_UPDATE_CHECK_INTERVAL`, `EOPDS_UPDATE_PRERELEASE`,
  `EOPDS_GITHUB_TOKEN`, `EOPDS_UPDATE_DOCKER[_IMAGE]`, `DOCKER_HOST`,
  `EOPDS_SELF_CONTAINER_ID`, `IN_CONTAINER`.
- `docker-compose.hnas.yml`: монтирование `/var/run/docker.sock` +
  `group_add: ["982"]` (GID docker на NAS).
- Документация: [self-update.md](self-update.md), обновлены
  [api.md](api.md), [../deploy/configuration.md](../deploy/configuration.md),
  [../deploy/docker.md](../deploy/docker.md).

Коммит: `feat(updater): самообновление Go-ядра + Docker OTA … (0.69.0)`.

**Известное ограничение**: рабочий контейнер на NAS собран локально
(`eopds-go:test`, без репозитория), поэтому OTA возвращает `local_image`.
Для реального OTA нужен образ в реестре (GHCR) + workflow по тегу — это
не сделано.

## Стек и раскладка

- **Go-монолит** (`eopds-go`, модуль `github.com/iAHTOH/eopds/eopds-go`),
  stdlib-роутер (`http.ServeMux`, `net/http` 1.22-роутинг), `html/template`.
- Python/Django **удалён** (остался только в истории git).
- Подкоманды: `eopds scan` (сканер), `eopds serve|admin` (сервер),
  `eopds version`.
- БД: PostgreSQL **и** SQLite через интерфейс `store.Store`; миграции в
  `internal/migrate/migrations/{pg,sqlite}/`. Схема **схлопнута** в единый
  `0001_baseline.sql` (обе СУБД), будущие изменения — новые файлы
  `0002_*.sql` и т.д. Сейчас: `0001_baseline` + `0002_user_management`
  (`schema_version = 12`).
- Встраивание: `go:embed` (шаблоны `internal/admin/templates/*.html`,
  статика `internal/admin/static/`, `internal/i18n/translations.json`).

### Внутренние пакеты (`eopds-go/internal/`)

| Пакет | Назначение |
|---|---|
| `admin` | HTTP-сервер: все маршруты (`server.go`), хендлеры, шаблоны, статика, middleware (auth, CSRF, роли), **самообновление** (`update.go`, `update_docker.go`, `settings_update.go`) |
| `auth` | пароли (hash/verify), сессии/cookie |
| `store` | интерфейс `Store` + реализации PG/SQLite, все запросы |
| `migrate` | версии схемы и миграции (pg/sqlite) |
| `config` | ENV + `config.json` |
| `mail` | письма (go-mail): шаблоны ru/en, отправка async |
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
  POST без сессии пропускается при Basic auth (`hasBasicAuth`).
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
- **Подтверждение e-mail**: ссылка `/verify?token=` + 6-значный код;
  `email_tokens.kind` ∈ `reset_password` | `verify_email` | `verify_email_code`.
- **Личные сообщения** `/messages*` + подписки (схема 11).
- **Управление пользователями** (схема 12): `/settings?sec=users`, `/invite`,
  `users.must_change_password`.
- **Самообновление** (0.69.0): проверка релизов GitHub, подмена бинарника,
  Docker OTA; `/settings?sec=updates`, `/api/admin/update*`.
- CSRF на всех POST-формах; журнал «Сообщения системы» (`/dashboard`, `system_events`).
- Профиль: аватар, имя, предпочтения (язык/тема/шрифт).

## Решения пользователя (не забывать)

- Принцип: «в БД не хранить секреты» — только хеши (SHA-256) токенов.
- Популярность = уникальные читатели; одна строка на (книга, пользователь).
- Docker: shell оставляем (дебаг), версии фиксируем (не `latest`).
- Коммиты — Conventional + русский (`feat(mail): …`, `docs: …`).
- Документация — часть Definition of Done в том же коммите.
- Не делать массовые `DELETE` без фильтра (был инцидент с `system_events`).
- **Разработка — в контейнере на NAS** (`dev-env`), правки через IDE на NAS.

## Правила и грабли

- Новая функция/API/конфиг → страница в `docs/` + строка в `docs/README.md`.
- Версия — SemVer, источник `VERSION` → ldflags `internal/version`.
  Схема меняется → новая миграция (pg+sqlite) + `schema_version` +1.
- Перед коммитом: `gofmt -l`, `go build ./...`, `go test -count=1 ./...`.
- Письма отправляются async; `/api/health` отдаёт фактический `schema_version`.
- **OTA/сокет**: непривилегированный UID 1000 + `/var/run/docker.sock`
  (root:docker) → нужен `group_add: ["982"]` в compose.
- **Локальный образ** (без `/` в имени) → OTA `local_image`; нужен реестр.

## Dev-среда на NAS (переезд)

Пользователь поднял контейнер `dev-env` (образ
`mcr.microsoft.com/devcontainers/go:latest`, `network_mode: host`):

- `/docker/dev-env/Project` → `/workspaces` (проекты);
- `/docker/dev-env/go-pkg-cache` → `/go/pkg` (кэш модулей);
- `/var/run/docker.sock` проброшен (сборка docker изнутри среды);
- `TZ=Europe/Moscow`.

Детали и шаги переезда — [dev-on-nas.md](dev-on-nas.md).

## Быстрый старт (локально)

```bash
docker compose -f docker-compose.hnas.yml up -d --build eopds-go
curl -s http://127.0.0.1:8088/api/health      # status/schema_version/version
docker exec -e PGPASSWORD=Apollon13 pg18 psql -U eopds_test -d eopds_test -c '\dt'
```

Тестовые учётки на NAS-стенде: все с паролем `Qwe!@#123`
(`admin`, `moderator`, `reader`). БД: пользователь/база `eopds_test`,
пароль `Apollon13`.

## Как начать новый чат

> «Продолжаем eopds. Прочитай `docs/go/checkpoint.md` и `docs/README.md`,
> кратко перескажи состояние. Задача: <…>»
