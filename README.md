# Easy OPDS — self-hosted OPDS book library in Go

**Version 0.67.3** · DB schema 11 · [На русском](README_RUS.md)

![Screenshot](Screenshot.webp)

Easy OPDS serves your personal e-book collection: it scans the library,
provides a web UI for browsing and reading, an admin panel, and an OPDS
catalog for e-readers. Reading apps (Moon+, FBReader, KOReader, PocketBook,
Aldiko and others) connect over the OPDS standard and download books straight
from your collection.

> **This is not a fork.** The project once had an idea and a Python/Django
> implementation. Today it is an independent, **completely new version written
> from scratch in Go**, keeping the idea, the name and the spirit. The Python
> code has been removed from the repository (it lives only in git history) and
> is not used in development — neither as a dependency nor as a template to
> copy from.

---

## At a glance

- **A single binary.** The whole application is one Go executable: standard
  library only, no CGO, no interpreter, no external services besides the DB.
- **Browser-based setup.** The `/install` wizard creates the DB schema and the
  root administrator. DB — **PostgreSQL** (recommended) or **SQLite**;
  migrations are applied automatically on startup.
- **Modern UI.** Light and dark themes, ru/en localization, responsive layout,
  consistent look of the portal and the admin panel.
- **Two OPDS profiles.** OPDS 1.2 (Atom) for maximum compatibility and
  OPDS 2.0 (JSON) for Readium-based clients — from the same data.

---

## Features

### Collection and catalog

- Go library scanner: parallel traversal, **FB2** and **ZIP archives with FB2**
  (including `.fb2.zip`), windows-1251 encoding, early exit after metadata,
  incremental scans (unchanged containers skipped by size and mtime).
- Library: catalogs and folders, books, book pages, authors, series, genres,
  alphabetical indexes, "new arrivals", search with live suggestions.
- OPDS 1.2 (Atom) and OPDS 2.0 (JSON); the format is negotiated via `Accept`
  or `?format=`: navigation, search, facets, acquisition links.

### Reading

- Built-in **FB2** reader (`/library/book/{id}/read`) with saved reading position.
- Downloads and on-the-fly **FB2 → EPUB** conversion: EPUB 2.0, EPUB 3.0 and
  **kepub** (for Kobo) — `?fmt=epub|epub2|epub3|kepub`.
- Personal bookshelf, ratings (5 stars with halves) and reviews,
  "popular books" by unique readers.

### Community and notifications

- **Direct messages**: one-to-one conversations, unread counters, live page
  updates, an e-mail notification when the recipient is away (one per thread).
- **Mail (SMTP)**: configured in the admin panel, connection and address (MX)
  checks, delivery log, password reset by link, address verification by link
  and by a 6-digit code.
- **New arrivals digest**: a scheduled e-mail summary for subscribers.
- "System messages": an event log on the dashboard (downloads, sign-ins, scan
  errors, settings changes) with `.log` export.

### Administration

- First-run wizard (`/install`), session-based sign-in, three roles:
  `admin` (root), `moderator`, `reader`.
- Dashboard with statistics, scan launch and progress, library cleanup,
  scan directory settings.
- User profile: avatar, display name, interface language, theme, reader font.
- CSRF protection on every form, rate limiting on sensitive pages,
  safe rendering of user content.

---

## Quick start (Docker)

```bash
# 1) PostgreSQL environment variables (sample — .env.example)
cp .env.example .env

# 2) Point docker-compose.go.yml at your collection (/books:ro volume)
#    or override it: EOPDS_BOOKS_DIR=/path/to/books

# 3) Build and run
docker compose -f docker-compose.go.yml up --build -d
```

Open **http://localhost:8080/** — the setup wizard starts: enter DB settings
(defaults match `.env`), create the root administrator, and set scan
directories.

The whole configuration lives in `./config/config.json` (mounted into the
container): easy to back up and edit from the host; restart the container
after changes.

---

## Building without Docker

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

For SQLite: `EOPDS_DB_TYPE=sqlite EOPDS_DB_PATH=/path/to/eopds.db`.
Subcommands: `eopds serve` (alias `admin`) — the HTTP server,
`eopds version` — the build version.

---

## Deployment contract (ENV)

| Variable | Purpose |
|---|---|
| `EOPDS_CONFIG_DIR` | config directory (default `/config`) |
| `EOPDS_ROOT_LIB` | library path (default `/books`) |
| `EOPDS_SERVER_ADDR` | server address (default `:8080`) |
| `EOPDS_DB_TYPE` | `postgres` or `sqlite` |
| `EOPDS_DB_HOST` / `EOPDS_DB_PORT` | PostgreSQL host/port |
| `EOPDS_DB_NAME` / `EOPDS_DB_USER` / `EOPDS_DB_PASSWORD` | DB credentials |
| `EOPDS_DB_PATH` | SQLite file path |

ENV takes precedence over `config.json`. See
[docs/deploy/configuration.md](docs/deploy/configuration.md).

---

## HTTP API (brief)

JSON endpoints; mutating requests require a CSRF token (HTTP Basic is exempt).

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/health` (alias `/healthz`) | status (`ok`/`no-db`/`error`), `schema_version`, build version, DB type |
| GET | `/api/version` | build version |
| GET | `/scan/status` | JSON status of the background scan |
| GET | `/opds*` | OPDS 1.2 / 2.0 catalog |
| GET | `/library/suggest` | live search suggestions |

Full route list — [docs/go/api.md](docs/go/api.md) (in Russian).

---

## Documentation

The full index — **[docs/README.md](docs/README.md)** (in Russian). Highlights:

**Architecture and operations**

- [docs/architecture.md](docs/architecture.md) — architecture;
- [docs/db-schema.md](docs/db-schema.md) — DB schema and migrations;
- [docs/deploy/docker.md](docs/deploy/docker.md) and
  [docs/deploy/configuration.md](docs/deploy/configuration.md) — deployment;
- [docs/security.md](docs/security.md) — security (CSRF),
  [docs/versioning.md](docs/versioning.md) — versions and schema.

**Go core**

- [docs/go/scanner.md](docs/go/scanner.md) — collection scanner;
- [docs/go/library.md](docs/go/library.md) — web library;
- [docs/go/opds.md](docs/go/opds.md) — OPDS catalog;
- [docs/go/reader.md](docs/go/reader.md) — built-in FB2 reader;
- [docs/go/epub.md](docs/go/epub.md) — FB2 → EPUB converter;
- [docs/go/mail.md](docs/go/mail.md) — mail, password reset, address verification;
- [docs/go/messages.md](docs/go/messages.md) — direct messages and subscriptions;
- [docs/go/profile-settings.md](docs/go/profile-settings.md) — profile and settings;
- [docs/go/system-events.md](docs/go/system-events.md) — event log;
- [docs/go/install.md](docs/go/install.md) — setup wizard;
- [docs/go/api.md](docs/go/api.md) — HTTP API.

**For developers**

- [docs/translating.md](docs/translating.md) — translations (a single `translations.json`);
- [docs/contributing.md](docs/contributing.md) — how to contribute;
- [docs/roadmap.md](docs/roadmap.md) — roadmap.

---

## Tech stack

| Layer | Implementation |
|---|---|
| Language | Go — the only language of the project |
| HTTP | standard library `net/http`, `ServeMux` routing (Go 1.22+) |
| Templates | `html/template`, embedded into the binary via `go:embed` |
| DB | PostgreSQL (pgx) or SQLite; own migrations + `schema_version` |
| Mail | SMTP, ru/en letter templates |
| Build | Docker (Alpine, no CGO); version from `VERSION` via `-ldflags` |

---

## Support

- **Forum**: [https://eopds.ru](https://eopds.ru)
- **GitHub**: [https://github.com/iAHTOH/eopds](https://github.com/iAHTOH/eopds)
- **License**: see [License](License).
