# Easy OPDS — домашняя OPDS-библиотека на Go

**Версия 0.67.3** · схема БД 11 · [English](README.md)

![Скриншот](Screenshot.webp)

Easy OPDS — сервер домашней коллекции электронных книг: сканер библиотеки,
веб-интерфейс для чтения, административная панель и OPDS-каталог для читалок.
Читалки (Moon+, FBReader, KOReader, PocketBook, Aldiko и другие) подключаются
к нему по стандарту OPDS и получают книги прямо из вашей коллекции.

> **Это не форк.** Раньше у проекта была идея, а реализация — на Python/Django.
> Сегодня это самостоятельная, **полностью новая версия, написанная с нуля на
> Go**, с сохранёнными идеей, названием и духом проекта. Python-код удалён из
> репозитория (остался только в истории git) и в разработке не используется —
> ни как зависимость, ни как образец для копирования.

---

## Кратко о главном

- **Один бинарник.** Вся программа — исполняемый файл на Go: только стандартная
  библиотека, без CGO, без интерпретатора и внешних сервисов, кроме СУБД.
- **Установка через браузер.** Мастер `/install` создаёт схему в БД и корневого
  администратора. БД — **PostgreSQL** (рекомендуется) или **SQLite**;
  миграции применяются автоматически при старте.
- **Современный интерфейс.** Светлая и тёмная темы, локализация ru/en,
  адаптивная вёрстка, единый стиль портала и админки.
- **Два протокола OPDS.** OPDS 1.2 (Atom) для максимальной совместимости и
  OPDS 2.0 (JSON) для Readium-совместимых клиентов — из одних и тех же данных.

---

## Возможности

### Коллекция и каталог

- Сканер коллекции на Go: параллельный обход каталогов, **FB2** и **ZIP-архивы
  с FB2** (в том числе `.fb2.zip`), кодировка windows-1251, ранний выход после
  метаданных, инкрементальный скан (пропуск неизменённых контейнеров по
  размеру и mtime).
- Библиотека: каталоги и папки, книги, карточки книг, авторы, серии, жанры,
  алфавитные указатели, «новые поступления», поиск с подсказками.
- OPDS 1.2 (Atom) и OPDS 2.0 (JSON); формат согласуется по `Accept`
  или `?format=`: навигация, поиск, фасеты, acquisition-ссылки.

### Чтение

- Онлайн-читалка **FB2** (`/library/book/{id}/read`) с сохранением позиции
  чтения.
- Скачивание файлов и конвертация **FB2 → EPUB** «на лету»: EPUB 2.0, EPUB 3.0
  и **kepub** (для Kobo) — `?fmt=epub|epub2|epub3|kepub`.
- Книжная полка пользователя, оценки (5 звёзд с половинками) и отзывы к книгам,
  «популярные книги» по уникальным читателям.

### Сообщество и уведомления

- **Личные сообщения**: диалоги между пользователями, непрочитанные, «живое»
  обновление страницы, письмо на e-mail при офлайне (одно на диалог).
- **Почта (SMTP)**: настройка в админке, проверка соединения и адресов (MX),
  журнал отправок, сброс пароля по ссылке, подтверждение адреса ссылкой и
  6-значным кодом.
- **Подписка на новинки**: сводка о новых поступлениях по расписанию.
- «Сообщения системы» — журнал событий на дашборде (скачивания, входы, ошибки
  скана, изменения настроек) с выгрузкой в `.log`.

### Администрирование

- Мастер первичной установки (`/install`), вход по сессии, три роли:
  `admin` (root), `moderator`, `reader`.
- Дашборд со статистикой, запуск сканирования и прогресс, очистка библиотеки,
  настройки каталогов сканирования.
- Профиль пользователя: аватар, имя, язык интерфейса, тема, шрифт читалки.
- CSRF-защита всех форм, ограничение частоты на чувствительных страницах,
  безопасный рендеринг пользовательского контента.

---

## Быстрый старт (Docker)

```bash
# 1) Переменные окружения для PostgreSQL (образец — .env.example)
cp .env.example .env

# 2) В docker-compose.go.yml укажите путь к коллекции (том /books:ro)
#    либо переопределите его: EOPDS_BOOKS_DIR=/путь/к/книгам

# 3) Сборка и запуск
docker compose -f docker-compose.go.yml up --build -d
```

Откройте **http://localhost:8080/** — запустится мастер установки: укажите
параметры БД (по умолчанию совпадают с `.env`), создайте корневого
администратора и задайте каталоги сканирования.

Вся конфигурация хранится в `./config/config.json` (монтируется в контейнер):
её удобно бэкапить и править с хоста; после правок перезапустите контейнер.

---

## Сборка без Docker

```bash
cd eopds-go
go build -ldflags "-X github.com/iAHTOH/eopds/eopds-go/internal/version.Version=$(cat ../VERSION)" \
  -o eopds ./cmd/eopds

# PostgreSQL
EOPDS_CONFIG_DIR=./config EOPDS_ROOT_LIB=/path/to/books \
EOPDS_DB_TYPE=postgres EOPDS_DB_HOST=localhost EOPDS_DB_NAME=eopds \
EOPDS_DB_USER=eopds EOPDS_DB_PASSWORD=secret \
./eopds serve
```

Для SQLite: `EOPDS_DB_TYPE=sqlite EOPDS_DB_PATH=/path/to/eopds.db`.
Подкоманды: `eopds serve` (синоним `admin`) — HTTP-сервер,
`eopds version` — версия сборки.

---

## Контракт развёртывания (ENV)

| Переменная | Назначение |
|---|---|
| `EOPDS_CONFIG_DIR` | каталог конфига (по умолчанию `/config`) |
| `EOPDS_ROOT_LIB` | путь к библиотеке (по умолчанию `/books`) |
| `EOPDS_SERVER_ADDR` | адрес сервера (по умолчанию `:8080`) |
| `EOPDS_DB_TYPE` | `postgres` или `sqlite` |
| `EOPDS_DB_HOST` / `EOPDS_DB_PORT` | хост/порт PostgreSQL |
| `EOPDS_DB_NAME` / `EOPDS_DB_USER` / `EOPDS_DB_PASSWORD` | доступ к БД |
| `EOPDS_DB_PATH` | путь к файлу SQLite |

ENV имеют приоритет над `config.json`. Подробнее —
[docs/deploy/configuration.md](docs/deploy/configuration.md).

---

## HTTP API (кратко)

JSON-эндпоинты; изменяющие запросы требуют CSRF-токен (HTTP Basic — исключение).

| Метод | Путь | Назначение |
|---|---|---|
| GET | `/api/health` (алиас `/healthz`) | состояние (`ok`/`no-db`/`error`), `schema_version`, версия сборки, тип БД |
| GET | `/api/version` | версия сборки |
| GET | `/scan/status` | JSON-статус фонового сканирования |
| GET | `/opds*` | OPDS 1.2 / 2.0 каталог |
| GET | `/library/suggest` | подсказки живого поиска |

Полный перечень маршрутов — [docs/go/api.md](docs/go/api.md).

---

## Документация

Полный индекс — **[docs/README.md](docs/README.md)**. Ключевое:

**Архитектура и эксплуатация**

- [docs/architecture.md](docs/architecture.md) — архитектура;
- [docs/db-schema.md](docs/db-schema.md) — схема БД и миграции;
- [docs/deploy/docker.md](docs/deploy/docker.md) и
  [docs/deploy/configuration.md](docs/deploy/configuration.md) — развёртывание;
- [docs/security.md](docs/security.md) — безопасность (CSRF),
  [docs/versioning.md](docs/versioning.md) — версии и схема БД.

**Go-ядро**

- [docs/go/scanner.md](docs/go/scanner.md) — сканер коллекции;
- [docs/go/library.md](docs/go/library.md) — веб-библиотека;
- [docs/go/opds.md](docs/go/opds.md) — OPDS-каталог;
- [docs/go/reader.md](docs/go/reader.md) — онлайн-читалка FB2;
- [docs/go/epub.md](docs/go/epub.md) — конвертер FB2 → EPUB;
- [docs/go/mail.md](docs/go/mail.md) — почта, сброс пароля, подтверждение адреса;
- [docs/go/messages.md](docs/go/messages.md) — личные сообщения и подписки;
- [docs/go/profile-settings.md](docs/go/profile-settings.md) — профиль и настройки;
- [docs/go/system-events.md](docs/go/system-events.md) — журнал событий;
- [docs/go/install.md](docs/go/install.md) — мастер установки;
- [docs/go/api.md](docs/go/api.md) — HTTP API.

**Для разработчиков**

- [docs/translating.md](docs/translating.md) — переводы (единый `translations.json`);
- [docs/contributing.md](docs/contributing.md) — как внести вклад;
- [docs/roadmap.md](docs/roadmap.md) — план развития.

---

## Технологии

| Слой | Реализация |
|---|---|
| Язык | Go — единственный язык проекта |
| HTTP | стандартная библиотека `net/http`, маршрутизация `ServeMux` (Go 1.22+) |
| Шаблоны | `html/template`, встроены в бинарник через `go:embed` |
| БД | PostgreSQL (pgx) или SQLite; собственные миграции + `schema_version` |
| Почта | SMTP, шаблоны писем ru/en |
| Сборка | Docker (Alpine, без CGO); версия из `VERSION` через `-ldflags` |

---

## Поддержка

- **Форум**: [https://eopds.ru](https://eopds.ru)
- **GitHub**: [https://github.com/iAHTOH/eopds](https://github.com/iAHTOH/eopds)
- **Лицензия**: см. [License](License).
