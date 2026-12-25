#!/usr/bin/env bash
# Builds a database from init.sql, then checks its scheduled jobs and visitor access.
# Connection comes from the standard PG* variables. Use an empty database:
# the checks seed made-up rows and expect them to be the only rows.
set -euo pipefail

dir="$(cd "$(dirname "$0")/.." && pwd)"

psql --no-psqlrc --set ON_ERROR_STOP=1 --quiet --file "$dir/init.sql"
psql --no-psqlrc --set ON_ERROR_STOP=1 --file "$dir/tests/jobs_off.sql"
psql --no-psqlrc --set ON_ERROR_STOP=1 --file "$dir/tests/visitor_access.sql"
