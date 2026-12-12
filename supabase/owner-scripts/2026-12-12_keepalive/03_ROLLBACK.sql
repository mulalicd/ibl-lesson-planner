-- Keepalive (2026-12-12) — ROLLBACK of 02_APPLY.sql. Removes the function. Safe to run twice.
-- After this the daily keepalive fails again and the project can be paused after 7 quiet days.
BEGIN;
DROP FUNCTION IF EXISTS public.keepalive();
COMMIT;
