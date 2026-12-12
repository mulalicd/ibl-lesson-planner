-- Keepalive (2026-12-12) — APPLY. Project: pfwxbsucgjlnimvxbpyk (IBL Lesson Planner production)
-- Why: Supabase pauses a Free project after 7 days without real database queries. The daily GitHub keepalive read
-- a table without signing in; since P1 (2026-11-06) that is refused BEFORE it reaches the database (401), so it no
-- longer counted, and the project was paused on 2026-12. This function gives the keepalive a real, harmless query:
-- it only returns the database clock. It reads no table and returns no data; signed-out visitors may call it.
-- ONE transaction: all or nothing; post-checks inside. Safe to run twice. Undo: 03_ROLLBACK.sql
BEGIN;
CREATE OR REPLACE FUNCTION public.keepalive()
RETURNS timestamptz
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = pg_catalog, pg_temp
AS $$ SELECT now() $$;
COMMENT ON FUNCTION public.keepalive() IS 'Daily GitHub keepalive (supabase-keepalive.yml): a real query that returns only the clock.';
REVOKE ALL ON FUNCTION public.keepalive() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.keepalive() TO anon, authenticated;

DO $$
BEGIN
  IF NOT has_function_privilege('anon', 'public.keepalive()', 'EXECUTE') THEN
    RAISE EXCEPTION 'CHECK FAILED: the keepalive cannot call the function';
  END IF;
  IF has_table_privilege('anon', 'public.plans', 'SELECT')
     OR has_table_privilege('anon', 'public.conversations', 'SELECT') THEN
    RAISE EXCEPTION 'CHECK FAILED: signed-out visitors could read data — rolled back';
  END IF;
  RAISE NOTICE 'OK: keepalive() ready; signed-out visitors still read no data';
END $$;
COMMIT;
