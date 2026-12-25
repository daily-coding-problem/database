#!/usr/bin/env bash
# Checks that connection settings in the caller's shell cannot send the checks, which drop
# and create tables, to another server (a bug this repository had).
# A first throwaway server stands in for a developer's own, and each case below starts a
# second one the way a developer would.
set -euo pipefail

dir="$(cd "$(dirname "$0")/.." && pwd)"

# The setup below drops a database, so a direct run must never use the caller's own connection.
if [ "${1-}" != --on-throwaway-server ]; then
  exec bash "$dir/scripts/with-postgres.sh" bash "$dir/tests/caller_settings.sh" --on-throwaway-server
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# with-postgres.sh creates testdb on whichever server it reaches, and stops if one is there.
# Without this one gone, a redirected run would stop early instead of reaching the tables.
psql --no-psqlrc --quiet --set ON_ERROR_STOP=1 --dbname postgres \
  --command 'CREATE DATABASE own' --command 'DROP DATABASE testdb'
export PGDATABASE=own
psql --no-psqlrc --quiet --set ON_ERROR_STOP=1 \
  --command 'CREATE TABLE users (email TEXT)' \
  --command "INSERT INTO users VALUES ('made-up-developer@example.test')"

cat >"$work/service.conf" <<CONF
[own]
host=$PGHOST
port=$PGPORT
user=$PGUSER
dbname=own
CONF

failed=0
check() {
  local name="$1" kept ok=1
  shift
  if ! env "$@" bash "$dir/scripts/with-postgres.sh" bash "$dir/tests/run.sh" >"$work/log" 2>&1; then
    cat "$work/log" >&2
    echo "FAIL $name: the checks did not run on their own server" >&2
    ok=0
  fi
  kept="$(psql --no-psqlrc --tuples-only --no-align --command 'SELECT * FROM users')"
  if [ "$kept" != 'made-up-developer@example.test' ]; then
    echo "FAIL $name: the developer's users table now holds: $kept" >&2
    ok=0
  fi
  if [ "$ok" -eq 1 ]; then
    echo "PASS $name: the checks ran on their own server"
  else
    failed=1
  fi
}

# Nothing listens for the checks on ::1, so a run sent there fails.
check PGHOSTADDR PGHOSTADDR=::1
check PGSERVICE PGSERVICE=own PGSERVICEFILE="$work/service.conf"
exit "$failed"
