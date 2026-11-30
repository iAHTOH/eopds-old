-- Миграция 11: личные сообщения (ЛС) и подписки на уведомления.
--
-- Личные сообщения спроектированы как «диалоги»: сейчас используется только
-- тип 'direct' (один на пару пользователей), но таблицы допускают и группы
-- ('group'), чтобы не менять схему при расширении.
--
-- Время — TEXT в ISO-8601 (UTC, как в остальных таблицах SQLite): с ним
-- корректно работают сравнения строк и CURRENT_TIMESTAMP.

CREATE TABLE dm_conversations (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    kind            TEXT NOT NULL DEFAULT 'direct'
                    CHECK (kind IN ('direct', 'group')),
    created_at      TEXT NOT NULL DEFAULT (CURRENT_TIMESTAMP),
    last_message_at TEXT
);
CREATE INDEX dm_conversations_last_idx ON dm_conversations (last_message_at DESC);

CREATE TABLE dm_participants (
    conversation_id INTEGER NOT NULL REFERENCES dm_conversations(id) ON DELETE CASCADE,
    user_id         INTEGER NOT NULL,
    joined_at       TEXT NOT NULL DEFAULT (CURRENT_TIMESTAMP),
    last_read_at    TEXT,
    hidden_at       TEXT,
    mute_email      INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (conversation_id, user_id)
);
CREATE INDEX dm_participants_user_idx ON dm_participants (user_id);

CREATE TABLE dm_messages (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    conversation_id INTEGER NOT NULL REFERENCES dm_conversations(id) ON DELETE CASCADE,
    sender_id       INTEGER NOT NULL,
    body            TEXT NOT NULL,
    created_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%d %H:%M:%f','now')),
    edited_at       TEXT,
    deleted_at      TEXT
);
CREATE INDEX dm_messages_conv_idx ON dm_messages (conversation_id, id);

CREATE TABLE dm_notifications (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id         INTEGER NOT NULL,
    conversation_id INTEGER NOT NULL REFERENCES dm_conversations(id) ON DELETE CASCADE,
    created_at      TEXT NOT NULL DEFAULT (CURRENT_TIMESTAMP),
    due_at          TEXT NOT NULL,
    sent_at         TEXT,
    error           TEXT
);
-- Один неотправленный пакет на пару (пользователь, диалог).
CREATE UNIQUE INDEX dm_notifications_pending_uidx
    ON dm_notifications (user_id, conversation_id) WHERE sent_at IS NULL;
CREATE INDEX dm_notifications_due_idx ON dm_notifications (due_at) WHERE sent_at IS NULL;

CREATE TABLE user_subscriptions (
    user_id    INTEGER NOT NULL,
    kind       TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (CURRENT_TIMESTAMP),
    PRIMARY KEY (user_id, kind)
);

-- Настройки отправки писем о новых поступлениях (в таблице settings).
INSERT OR IGNORE INTO settings (key, value)
    VALUES ('subscriptions.new_books_interval_hours', '24'),
           ('subscriptions.new_books_period_days', '1');

UPDATE app_meta SET schema_version = 11 WHERE id = 1;
