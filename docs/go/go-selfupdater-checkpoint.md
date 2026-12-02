# Точка остановки: go-selfupdater + интеграция (для нового чата)

Срез состояния задачи «самообновление + Telegram-бот» на момент перехода в новый чат.
Текущая фаза — **самообновление**. Telegram-бот — следующим этапом, ещё не начат.

## Что уже сделано (готово и запушено)

### Модуль `github.com/iAHTOH/go-selfupdater` (отдельный публичный репозиторий)
- Локальная папка: `~/go-selfupdater` (ВНЕ рабочей области IDE eopds!).
- GitHub: https://github.com/iAHTOH/go-selfupdater — ветка `main`, тег **`v0.1.0`** (указывает на `d9fa60f`).
- Реализовано: `Config`, `Status`, `Hooks`; детект среды (контейнер / права),
  проверка GitHub Releases, SHA-256 через `checksums.txt`, HTTP-хендлеры
  (`StatusHandler`/`CheckHandler`/`ApplyHandler`), фоновый тикер, рестарт через
  `exec(2)` (Unix) / `os.Exit` (Windows).
- Перед релизом добавлено (коммит `d9fa60f`):
  - проверка записи **и файла, и родительской директории** (`ETXTBSY`-safe rename),
    симлинки резолвятся через `filepath.EvalSymlinks`;
  - защита от параллельного запуска: `atomic.Bool` для Apply/CheckNow,
    `ErrUpdateInProgress`, хендлеры отвечают `409 Conflict`;
  - `httpSource`: скачивание ассетов и `checksums.txt` идёт через `Config.HTTPClient`
    (прокси/таймауты);
  - `go-selfupdate` = **v1.7.1**, `go 1.26.0` — **осознанный выбор «мы в приоритете»**
    (остальные проекты пусть подтягивают Go 1.26+).
- Тесты: `go test -race ./...` — зелёные; vet/gofmt чисто; кросс-сборка windows/arm64 ок.

## Текущая задача (следующий шаг) — интеграция в `eopds`

ВАЖНО про порядок: **переезд репозитория отложен до окончания реализации обновлений**
(пользователь: «Еще не переезжали. После реализации обновлений»). Репозиторий сейчас
`iAHTOH/eopds`, модуль `github.com/iAHTOH/eopds/eopds-go`.

Полное ТЗ интеграции (было дано в предыдущем чате), этапы:

1. **Подключение/конфигурация** (`eopds-go`):
   - добавить `github.com/iAHTOH/go-selfupdater` в `eopds-go/go.mod`;
   - ENV: `EOPDS_UPDATE_CHECK_INTERVAL` (6h, `0` — выключить), `EOPDS_UPDATE_PRERELEASE`
     (bool, false), `EOPDS_GITHUB_TOKEN` (опц.);
   - `selfupdater.New(...)` при `serve`: `CurrentVersion` из `internal/version.Version`,
     `RepoOwner=iAHTOH`, `RepoName=eopds`, `AssetPrefix=eopds`;
   - `Hooks.OnUpdateAvailable` -> запись в системный журнал событий eopds;
     `Hooks.BeforeRestart` -> `srv.Shutdown(5s)`, остановка сканера, закрытие БД;
   - `upd.Start(ctx)` в жизненном цикле сервера.
2. **HTTP API + безопасность** (только role `admin` + CSRF на POST):
   - `GET  /api/admin/update` -> `StatusHandler()`
   - `POST /api/admin/update/check` -> `CheckHandler()`
   - `POST /api/admin/update/apply` -> `ApplyHandler()`
3. **UI админки + переводы** (`translations.json` ru/en):
   - блок версии/обновлений на дашборде/в настройках; кнопки «Проверить/Обновить»;
   - логика по `GET /api/admin/update`: `update_available`, `can_self_update`,
     `in_container` (подсказка `docker compose pull && docker compose up -d`),
     иначе — сообщение про ручное обновление; опрос `/api/health` до подъёма.
4. **Релизы/документация**:
   - `.goreleaser.yaml` в корне `eopds`: сборка `eopds-go/cmd/eopds`,
     `-ldflags "-X github.com/iAHTOH/eopds/eopds-go/internal/version.Version={{.Version}}"`,
     linux amd64/arm64, `checksums.txt`, шаблон `eopds_{{ .Version }}_{{ .Os }}_{{ .Arch }}`;
   - проверить `Dockerfile.go` (контейнер определяется `/.dockerenv`, опц. `ENV IN_CONTAINER=true`);
   - дополнить `docs/deploy/configuration.md` и `docs/go/api.md`;
   - `go build ./...` и `go test ./...` в `eopds-go`.

## Подключение модуля локально (пока не опубликованы релизы eopds)

Чтобы использовать только что сделанный модуль до публикации тега в проде, для разработки
можно добавить `replace` в `eopds-go/go.mod`:
```
replace github.com/iAHTOH/go-selfupdater => ../go-selfupdater
```
(на CI/релизе — убрать и использовать тег `v0.1.0`).

## Заметки по окружению
- Корень рабочей области IDE — `/home/ahtoh/eopds`. Модуль go-selfupdater лежит в
  `~/go-selfupdater` (вне области): пути к нему из инструментов IDE `../go-selfupdater/...`.
- `gh` CLI авторизован под `iAHTOH`.
- Проблема с `git commit -F - <<HEREDOC` и `$(...)` — блокируются политикой;
  использовать `git commit -m "..." -m "..."` и отдельные команды.

## Следующее действие в новом чате
Начать **этап 1 интеграции**: изучить `eopds-go/cmd/eopds` (init сервера, `ServeMux`,
middleware admin/CSRF, lifecycle), затем подключить модуль и добавить конфигурацию.
