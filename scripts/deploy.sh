#!/bin/bash
# Deploys the backend to the Supabase project from this Mac. Reads supabase/.env.deploy (see
# supabase/.env.deploy.example), then:
#   1. runs scripts/check.sh, unless --skip-checks
#   2. lists pending migrations and asks before changing anything
#   3. makes a fresh purge secret and sets it as a function secret, pushes migrations, writes the
#      purge URL and secret to Vault for the cron job, and deploys the purge function
# Migrations are expand-only, so the deployed function keeps working until the last step.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f supabase/.env.deploy ]; then
  echo "Missing supabase/.env.deploy. Copy supabase/.env.deploy.example and fill it in." >&2
  exit 1
fi
set -a
source supabase/.env.deploy
set +a

if [ "${1:-}" != "--skip-checks" ]; then
  scripts/check.sh
fi

printf '\n== Supabase project %s\n' "$SUPABASE_PROJECT_REF"
supabase migration list --db-url "$SUPABASE_DB_URL"
read -r -p "Deploy to $SUPABASE_PROJECT_REF? [y/N] " answer
if [ "$answer" != "y" ] && [ "$answer" != "Y" ]; then
  echo "Stopped before changing anything."
  exit 1
fi

# Nobody handles the secret: each deploy makes a new one and sets it in both places
purge_secret="$(openssl rand -hex 24)"
supabase secrets set --project-ref "$SUPABASE_PROJECT_REF" PURGE_SECRET="$purge_secret"

supabase db push --db-url "$SUPABASE_DB_URL"

psql "$SUPABASE_DB_URL" -q -v ON_ERROR_STOP=1 \
  -v purge_url="https://$SUPABASE_PROJECT_REF.supabase.co/functions/v1/purge" \
  -v purge_secret="$purge_secret" <<'SQL'
select set_config('deploy.purge_url', :'purge_url', false),
  set_config('deploy.purge_secret', :'purge_secret', false) \g /dev/null
do $$
declare
  entry record;
begin
  for entry in select * from (values
    ('purge_url', current_setting('deploy.purge_url')),
    ('purge_secret', current_setting('deploy.purge_secret'))
  ) v(name, value) loop
    if exists (select 1 from vault.secrets where name = entry.name) then
      perform vault.update_secret((select id from vault.secrets where name = entry.name), entry.value);
    else
      perform vault.create_secret(entry.value, entry.name);
    end if;
  end loop;
end;
$$;
SQL

supabase functions deploy --project-ref "$SUPABASE_PROJECT_REF"
printf '\nDeployed. Run supabase/scripts/smoke.sh against the project to check it.\n'
