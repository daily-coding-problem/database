#!/usr/bin/env bash
# Loads init.sql into the database named by the PG* variables and saves psql's own
# column lists, which the banner's window shows.
# usage: capture.sh <out dir>
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$1"

psql --no-psqlrc --set ON_ERROR_STOP=1 --quiet --file "$root/init.sql"
psql --no-psqlrc --set ON_ERROR_STOP=1 -c '\d leetcode.problems' >"$out/problems.txt"
psql --no-psqlrc --set ON_ERROR_STOP=1 -c '\d leetcode.study_plans' -c '\d leetcode.study_plan_problems' >"$out/study-plans.txt"
psql --no-psqlrc --set ON_ERROR_STOP=1 -c '\d cron_jobs' >"$out/jobs.txt"
