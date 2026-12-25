-- Checks that a database fresh from init.sql has all three scheduled jobs switched off, so
-- that nothing is emailed or deleted before someone switches a job on. Run after init.sql.

DO $$
DECLARE
    jobs TEXT;
BEGIN
    SELECT string_agg(format('%s: %s', name, COALESCE(enabled::TEXT, 'null')), ', ' ORDER BY id)
    INTO jobs
    FROM cron_jobs;

    IF jobs IS DISTINCT FROM 'Send Daily Coding Problems: false, Handle Expired Tokens: false, Anonymize User Data Clean Up: false' THEN
        RAISE EXCEPTION 'scheduled jobs after init.sql: %', jobs;
    END IF;
    RAISE NOTICE 'PASS all three scheduled jobs start switched off';
END
$$;
