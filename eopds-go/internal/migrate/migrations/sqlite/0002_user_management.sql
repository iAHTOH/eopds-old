-- Миграция 0002: управление пользователями — принудительная смена пароля.
--
-- См. комментарий в migrations/pg/0002_user_management.sql.
-- schema_version 11 -> 12.

ALTER TABLE users
    ADD COLUMN must_change_password INTEGER NOT NULL DEFAULT 0;

UPDATE app_meta SET schema_version = 12 WHERE id = 1;
