-- Keepalive (2026-12-12) — PREVIEW, read only. Changes nothing. Project: pfwxbsucgjlnimvxbpyk.
-- ONE result table (the SQL editor shows only the last result).
SELECT 'keepalive function exists already?' AS check,
       (to_regprocedure('public.keepalive()') IS NOT NULL)::text AS answer
UNION ALL
SELECT 'signed-out visitors can read plans? (must stay false)',
       has_table_privilege('anon', 'public.plans', 'SELECT')::text
UNION ALL
SELECT 'signed-out visitors can read conversations? (must stay false)',
       has_table_privilege('anon', 'public.conversations', 'SELECT')::text;
