#!/usr/bin/env bash
# Starts a throwaway PostgreSQL that listens on 127.0.0.1 only, runs a command against it,
# then stops and deletes it. No stored secret and no outside database.
# usage: with-postgres.sh <command> [args...]
set -euo pipefail
dir=$(mktemp -d)
cleanup() { pg_ctl -D "$dir/data" -m immediate -w stop >/dev/null 2>&1 || true; rm -rf "$dir"; }
trap cleanup EXIT
# libpq lets a named service and PGHOSTADDR win over PGHOST, so either one left in the caller's
# shell would send the command, and init.sql's DROP TABLE lines, to another server.
unset PGSERVICE PGHOSTADDR
export PGHOST=127.0.0.1 PGPORT=$((20000 + RANDOM % 20000)) PGUSER=check PGDATABASE=testdb
initdb -D "$dir/data" -U "$PGUSER" --auth=trust --locale=C -E UTF8 >/dev/null
if ! pg_ctl -D "$dir/data" -w -l "$dir/log" \
  -o "-p $PGPORT -c listen_addresses=127.0.0.1 -c unix_socket_directories=''" start >/dev/null; then
  # The exit trap deletes the log, so print it before exiting.
  cat "$dir/log" >&2
  exit 1
fi
createdb "$PGDATABASE"
"$@"
