#!/bin/bash
# Runs every backend check: formatting, lint, the score-vector sync, pgTAP, and the Storage and
# Edge Function tests. It starts the local stack if it isn't running, resets the local database,
# and serves the functions for the duration. deploy.sh runs this first.
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n== %s\n' "$1"; }

step "Format and lint"
(cd supabase/functions && deno fmt --check && deno lint)

step "Score vectors match the shared fixture"
deno run --allow-read --allow-write supabase/scripts/score-vector-test.ts
git diff --exit-code supabase/tests/01_score_vectors.test.sql

step "Local stack"
supabase status > /dev/null 2>&1 || supabase start
supabase db reset

step "pgTAP"
supabase test db

step "Storage and Edge Function tests"
env_file=supabase/functions/.env.local
[ -f "$env_file" ] || env_file=supabase/functions/.env.example
supabase functions serve --env-file "$env_file" > tmp/functions-check.log 2>&1 &
serve_pid=$!
trap 'kill $serve_pid 2> /dev/null || true' EXIT
# Ready once purge itself answers, refusing the missing secret
for _ in $(seq 90); do
  status="$(curl -s -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:54321/functions/v1/purge)"
  [ "$status" = "401" ] && break
  sleep 1
done
supabase/scripts/test-functions.sh

printf '\nAll checks passed.\n'
