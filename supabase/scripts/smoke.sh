#!/bin/bash
# Runs the end-to-end smoke test. Locally it uses seeded users and checks Storage, so run
# `supabase db reset` first and serve the functions. For the cloud project, set API_URL,
# ANON_KEY, SMOKE_EMAIL_A, SMOKE_EMAIL_B, SMOKE_EMAIL_C, and SMOKE_PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/../.."

if [ -z "${API_URL:-}" ]; then
  eval "$(supabase status -o env | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=')"
  export API_URL ANON_KEY SERVICE_ROLE_KEY
fi
deno run --allow-net --allow-env supabase/scripts/smoke.ts
