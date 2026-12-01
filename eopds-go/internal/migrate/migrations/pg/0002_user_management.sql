-- Миграция 0002: управление пользователями — принудительная смена пароля.
--
-- Добавляет флаг must_change_password: если пароль задан администратором или
-- модератором при создании/сбросе, при следующем входе пользователь обязан
-- сменить его. Пользователь, задавший пароль сам (регистрация по приглашению),
-- флаг не получает.
--
-- schema_version 11 -> 12.

ALTER TABLE public.users
    ADD COLUMN must_change_password boolean DEFAULT false NOT NULL;

-- Приглашения хранят только хеш токена (как email_tokens); колонка token
-- переименовываться не будем — семантика: SHA-256(hex) токена из письма.
COMMENT ON COLUMN public.invites.token IS 'SHA-256 (hex) одноразового токена приглашения';

UPDATE public.app_meta SET schema_version = 12 WHERE id = 1;
