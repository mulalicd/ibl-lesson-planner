#!/usr/bin/env bash
# LOCAL TEST ONLY — keepalive rehearsal (E-18): production-shaped copy (live schema + P1 A + P1 B + P2 + P5 + P6
# conversations) → preview → apply twice → signed-out checks → rollback twice → apply again.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PG_BIN="${PG_BIN:-/usr/lib/postgresql/16/bin}"
D="${KA_TEST_DIR:-/var/lib/postgresql/ibl-keepalive-rehearsal}"
O="$ROOT/supabase/owner-scripts"; K="$O/2026-12-12_keepalive"; T="$ROOT/supabase/tests"
as_pg() { if [ "$(id -un)" = postgres ]; then bash -c "$1"; else su postgres -c "$1"; fi; }
rm -rf "$D"; as_pg "mkdir -p $D && $PG_BIN/initdb -D $D/data -A trust >/dev/null && $PG_BIN/pg_ctl -D $D/data -o '-p 55437 -k $D' -l $D/log -w start >/dev/null"
trap 'as_pg "$PG_BIN/pg_ctl -D $D/data stop -m fast >/dev/null" || true; rm -rf "$D"' EXIT
P="psql -h $D -p 55437 -U postgres -v ON_ERROR_STOP=1 -q -X"; Q="$P -A -t"
step() { printf '\n=== %s\n' "$*"; }

step "1. Production-shaped copy"
$P -f "$T/00_local_supabase_mock.sql" -f "$ROOT/supabase/schema/live_schema_2026-11-06.sql"
$P -c "SET ROLE supabase_auth_admin" -c "INSERT INTO auth.users(email) VALUES ('direktor@idss.ba'),('teacher.a@idss.ba')"
for s in 2026-11-06_p1-a-roles-ownership 2026-11-06_p1-b-row-level-security 2026-11-10_p2-plans-metadata 2026-11-14_p5-favourites-authors 2026-11-14_p6-plan-conversations; do $P -f "$O/$s/02_APPLY.sql" >/dev/null 2>&1; done
$P -c "INSERT INTO public.plans(language,subject,grade,topic,tier,plan_text,owner_id) SELECT 'bosnian','Biologie',5,'x','MICRO','t',id FROM auth.users LIMIT 1"

step "2. Preview, apply twice"
$P -A -F ' | ' -f "$K/01_PREVIEW_read_only.sql"
$P -f "$K/02_APPLY.sql" 2>&1 | grep -o "OK:.*\|ERROR:.*\|CHECK FAILED.*" || true
$P -f "$K/02_APPLY.sql" 2>&1 | grep -o "OK:.*\|ERROR:.*\|CHECK FAILED.*" || true

step "3. Checks as the keepalive (signed out) and as a teacher"
$P -f "$T/10_test_helpers.sql"
TA=$($Q -c "select id from auth.users where email='teacher.a@idss.ba'")
$P -v ta="$TA" >/dev/null <<'SQL'
SELECT test.expect('ka','signed out: keepalive() runs a real query','true','anon',NULL,$$select (public.keepalive() is not null)::text$$);
SELECT test.expect('ka','signed out: still no plans','DENIED','anon',NULL,$$select count(*)::text from public.plans$$);
SELECT test.expect('ka','signed out: still no conversations','DENIED','anon',NULL,$$select count(*)::text from public.conversations$$);
SELECT test.expect('ka','teacher: keepalive() also allowed','true','authenticated',:'ta',$$select (public.keepalive() is not null)::text$$);
SELECT test.expect('ka','teacher: plans still readable (DL-P09)','1','authenticated',:'ta',$$select count(*)::text from public.plans$$);
SQL

step "4. Rollback twice, apply again"
$P -f "$K/03_ROLLBACK.sql" >/dev/null; $P -f "$K/03_ROLLBACK.sql" >/dev/null
echo "function gone: $($Q -c "select to_regprocedure('public.keepalive()') is null")"
$P -f "$K/02_APPLY.sql" 2>&1 | grep -o "OK:.*\|ERROR:.*" || true

step "RESULTS"
$Q -F ' | ' -c "select phase, label, expected, actual, CASE WHEN pass THEN 'PASS' ELSE 'FAIL' END from test.results order by id"
FAILS=$($Q -c "select count(*) from test.results where not pass"); echo "FAILED $FAILS"; [ "$FAILS" = 0 ]
