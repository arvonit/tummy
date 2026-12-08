#!/bin/bash
# Runs the Storage and Edge Function tests against the local stack. Start the stack with
# `supabase start` and the functions with
# `supabase functions serve --env-file supabase/functions/.env.local` first.
set -euo pipefail
cd "$(dirname "$0")/../.."

eval "$(supabase status -o env | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY|DB_URL)=')"
export API_URL ANON_KEY SERVICE_ROLE_KEY DB_URL
deno test --allow-net --allow-env --allow-run --allow-read supabase/functions/tests "$@"
