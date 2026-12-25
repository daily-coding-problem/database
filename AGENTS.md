# Agent instructions

- Checks run locally through Flox and Bellows. There are no hosted workflows.
- Before each push, after committing:
  `bellows verify --repository daily-coding-problem/database --base origin/main --profile local`
  It loads `init.sql` into a throwaway PostgreSQL 17 on 127.0.0.1 and runs `tests/jobs_off.sql` and `tests/visitor_access.sql`, then deletes it.
  `tests/caller_settings.sh` checks that `PGSERVICE` and `PGHOSTADDR` in the caller's shell cannot send that run to another server.
- Never point the checks at a live database.
