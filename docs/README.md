# Документация Easy OPDS (eopds)

Это индекс всей документации проекта. Документация — часть Definition of Done:
любая новая функция, команда или API получают страницу здесь, в том же коммите.

## Как читать эту документацию

- **Пользователям** — раздел [Руководство пользователя](#руководство-пользователя).
- **Администраторам серверов** — раздел [Развёртывание](#развёртывание).
- **Разработчикам** — раздел [Разработка](#разработка).

## Структура

### Обзор
- [architecture.md](architecture.md) — общая архитектура системы (Go).
- [security.md](security.md) — безопасность: CSRF-защита форм (токены, cookie, исключения, как добавить форму).
- [versioning.md](versioning.md) — версионирование, схема БД, проверка обновлений.
- [db-schema.md](db-schema.md) — схема БД Go-ядра: таблицы, индексы, миграции (`schema_version` 12).
- [roadmap.md](roadmap.md) — план развития проекта.
- [migration.md](migration.md) — план переезда в самостоятельный репозиторий `eopds` (выход из форка, выполнить перед первым релизом).

### Развёртывание
- [deploy/docker.md](deploy/docker.md) — запуск в Docker (PostgreSQL и SQLite).
- [deploy/configuration.md](deploy/configuration.md) — все параметры конфигурации (ENV и config.json).
- [deploy/hnas.md](deploy/hnas.md) — тестовый стенд на домашнем NAS: железо, диски, нюансы для оптимизации сканера.
- [deploy/baseline-scan.md](deploy/baseline-scan.md) — baseline первого полного скана реальной библиотеки (710k книг, 1 ч 26 мин) — отправная точка для замеров производительности.

### Разработка
- [architecture.md](architecture.md) — как устроен код.
- [go/README.md](go/README.md) — Go-ядро `eopds-go` (сканер, веб-библиотека, админка, OPDS).
- [go/scanner.md](go/scanner.md) — сканер коллекции: обход, архивы, метаданные, инкрементальность.
- [go/install.md](go/install.md) — мастер первичной установки (root-админ, БД).
- [go/i18n-themes.md](go/i18n-themes.md) — темы оформления и локализация (ru/en).
- [go/api.md](go/api.md) — HTTP API Go-сервиса: маршруты, `/api/health`, `/api/version`, статус скана.
- [go/updater.md](go/updater.md) — самообновление (in-place self-update): Docker OTA и подмена бинарника, по образцу nginx-ui.
- [go/self-update.md](go/self-update.md) — реализованное самообновление: go-selfupdater, раздел «Обновления», API `/api/admin/update*`, ENV.
- [prompt-updater-telegram.md](prompt-updater-telegram.md) — ТЗ-промт на два блока перед релизом: самообновление и Telegram-бот.
- [go/library.md](go/library.md) — веб-библиотека Go (`/library/*`, алфавитный указатель, каркас страниц).
- [go/reader.md](go/reader.md) — онлайн-читалка FB2 (`/library/book/{id}/read`, `/html`, `/progress`).
- [go/opds.md](go/opds.md) — OPDS-каталог (1.2 Atom и 2.0 JSON), маршруты `/opds*`, acquisition/search.
- [go/epub.md](go/epub.md) — конвертер FB2→EPUB (2.0/3.0/kepub), `?fmt=` в download, структура EPUB.
- [go/mail.md](go/mail.md) — почта (SMTP): раздел «Почта (SMTP)», проверка адресов (MX), журнал отправок, сброс пароля по e-mail.
- [go/messages.md](go/messages.md) — личные сообщения (`/messages/*`): диалоги, непрочитанные, очередь писем, подписка на новинки.
- [go/system-events.md](go/system-events.md) — «Сообщения системы» на дашборде: журнал событий, категории, ротация, скачивание `.log`.
- [go/profile-settings.md](go/profile-settings.md) — профиль пользователя (`/settings/profile`) и раздел «Настройки» (`/settings`): аватар, предпочтения, меню по ролям.
- [go/users.md](go/users.md) — управление пользователями в «Настройки → Пользователи» и приглашения по e-mail (`/invite`).
- [translating.md](translating.md) — как сделать перевод (для пулл-реквестов).
- [contributing.md](contributing.md) — как внести вклад в проект.

### Прочее
- [forum.md](forum.md) — интеграция с форумом eopds.ru (виджеты, источники).
- [go/checkpoint.md](go/checkpoint.md) — точка останова: где остановились и с чего продолжить.
- [go/dev-on-nas.md](go/dev-on-nas.md) — разработка в контейнере `dev-env` на NAS: раскладка, права, ограничения, переезд.
- [deploy/dev-env/README.md](deploy/dev-env/README.md) — образ `dev-env` и OMV-стек: Dockerfile, compose, `GH_TOKEN`/git, права.
- [de

- Формат — Markdown (GFM).
- Код и имена — в обратных кавычках.
- Пути к файлам — относительно корня репозитория.
- Язык документации — русский (по умолчанию); переводы — в `docs/<lang>/`.
