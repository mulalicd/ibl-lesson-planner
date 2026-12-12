# Applied to production — 2026-12-12

- 01_PREVIEW: keepalive exists = false; anon reads plans = false; anon reads conversations = false.
- 02_APPLY: run by the Director, "prošlo uredu" (success).
- Verified by the ACA: `POST /rest/v1/rpc/keepalive` with the publishable key → `"2026-12-12T13:02:32…+00:00"`;
  `GET /rest/v1/plans` with the same key → 401 (signed-out visitors still read no data).
