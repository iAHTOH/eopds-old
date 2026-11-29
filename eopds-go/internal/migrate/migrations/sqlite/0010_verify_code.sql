-- Миграция 10: 6-значный код подтверждения адреса электронной почты.
--
-- Подтверждение адреса теперь можно пройти двумя способами из ОДНОГО письма:
--   * переход по ссылке /verify?token=...  → kind = 'verify_email';
--   * ввод 6-значного кода в профиле        → kind = 'verify_email_code'.
--
-- Код хранится в той же таблице email_tokens (только SHA-256), но под
-- отдельным видом: ссылка и код гасятся независимо и не «сжигают» друг друга.
-- SQLite не умеет менять CHECK «на месте», поэтому таблицу пересоздаём, а
-- данные переносим (старые токены сохраняются).

PRAGMA foreign_keys = OFF;

CREATE TABLE email_tokens_new (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    email      TEXT    NOT NULL,
    kind       TEXT    NOT NULL
               CHECK (kind IN ('reset_password', 'verify_email',
                      'verify_email_code')),
    token_hash TEXT    NOT NULL,
    ts         INTEGER NOT NULL,
    expires_at INTEGER NOT NULL,
    used_at    INTEGER NOT NULL DEFAULT 0
);

INSERT INTO email_tokens_new (id, user_id, email, kind, token_hash, ts, expires_at, used_at)
    SELECT id, user_id, email, kind, token_hash, ts, expires_at, used_at FROM email_tokens;

DROP TABLE email_tokens;
ALTER TABLE email_tokens_new RENAME TO email_tokens;

CREATE UNIQUE INDEX email_tokens_hash_uidx ON email_tokens (token_hash);
CREATE INDEX email_tokens_user_idx ON email_tokens (user_id, kind);

PRAGMA foreign_keys = ON;

UPDATE app_meta SET schema_version = 10 WHERE id = 1;
