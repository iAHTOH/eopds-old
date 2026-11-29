-- Миграция 10: 6-значный код подтверждения адреса электронной почты.
--
-- Подтверждение адреса теперь можно пройти двумя способами из ОДНОГО письма:
--   * переход по ссылке /verify?token=...  → kind = 'verify_email';
--   * ввод 6-значного кода в профиле        → kind = 'verify_email_code'.
--
-- Код хранится в той же таблице email_tokens (только SHA-256), но под
-- отдельным видом: ссылка и код гасятся независимо и не «сжигают» друг друга.
-- Поэтому расширяем CHECK на колонке kind. PostgreSQL не умеет менять CHECK
-- «на месте» — пересоздаём его через снятие и добавление ограничения; данные
-- и индексы сохраняются.

ALTER TABLE email_tokens DROP CONSTRAINT IF EXISTS email_tokens_kind_check;
ALTER TABLE email_tokens
    ADD CONSTRAINT email_tokens_kind_check
    CHECK (kind IN ('reset_password', 'verify_email', 'verify_email_code'));

UPDATE app_meta SET schema_version = 10 WHERE id = 1;
