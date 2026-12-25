-- Checks that a visitor role cannot read or write the five subscriber tables,
-- while the connecting owner role still can, and cannot add a scheduled job, a
-- problem or a study plan (both bugs this repository had). Run after init.sql
-- on an empty database. The visitor grants below mirror the defaults Supabase
-- gives its anon role, so a missing row policy is what the checks exercise.

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'visitor') THEN
        CREATE ROLE visitor NOLOGIN;
    END IF;
END
$$;

GRANT USAGE ON SCHEMA public, leetcode TO visitor;
GRANT SELECT, INSERT, UPDATE, DELETE ON
    users, user_subscriptions, user_study_plans, user_study_plan_problems, user_seen_problems,
    cron_jobs, leetcode.problems, leetcode.study_plans, leetcode.study_plan_problems
    TO visitor;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public, leetcode TO visitor;

-- Made-up records only.
INSERT INTO leetcode.study_plans (slug, name, expected_number_of_problems, description)
VALUES ('made-up-plan', 'Made-up plan', 1, 'Test data');

INSERT INTO leetcode.problems (question_id, title, slug, difficulty)
VALUES (9001, 'Made-up problem', 'made-up-problem', 'Easy');

INSERT INTO users (email, timezone, is_subscribed, unsubscribe_token)
VALUES ('made-up-subscriber@example.test', 'UTC', TRUE, 'made-up-token');

INSERT INTO user_subscriptions (user_id, study_plan_id)
SELECT u.id, p.id
FROM users u, leetcode.study_plans p
WHERE u.email = 'made-up-subscriber@example.test' AND p.slug = 'made-up-plan';

INSERT INTO user_study_plans (user_id, study_plan_id)
SELECT u.id, p.id
FROM users u, leetcode.study_plans p
WHERE u.email = 'made-up-subscriber@example.test' AND p.slug = 'made-up-plan';

INSERT INTO user_study_plan_problems (user_id, study_plan_id, problem_id)
SELECT u.id, p.id, pr.id
FROM users u, leetcode.study_plans p, leetcode.problems pr
WHERE u.email = 'made-up-subscriber@example.test'
  AND p.slug = 'made-up-plan'
  AND pr.question_id = 9001;

INSERT INTO user_seen_problems (user_id, problem_id, problem_sent_at, status)
SELECT u.id, pr.id, CURRENT_TIMESTAMP, 'PROBLEM_SENT'
FROM users u, leetcode.problems pr
WHERE u.email = 'made-up-subscriber@example.test' AND pr.question_id = 9001;

DO $$
DECLARE
    subscriber_tables TEXT[] := ARRAY['users', 'user_subscriptions', 'user_study_plans',
                                      'user_study_plan_problems', 'user_seen_problems'];
    t TEXT;
    stmt TEXT;
    n INTEGER;
    rls BOOLEAN;
    denied BOOLEAN;
    uid INTEGER;
    pid INTEGER;
    plan_id INTEGER;
BEGIN
    SELECT id INTO uid FROM users WHERE email = 'made-up-subscriber@example.test';
    SELECT id INTO pid FROM leetcode.problems WHERE question_id = 9001;
    SELECT id INTO plan_id FROM leetcode.study_plans WHERE slug = 'made-up-plan';

    -- Owner: row level security is on, and the owner still reads its seeded row.
    FOREACH t IN ARRAY subscriber_tables LOOP
        SELECT relrowsecurity INTO rls FROM pg_class WHERE oid = ('public.' || t)::regclass;
        IF NOT rls THEN
            RAISE EXCEPTION 'row level security is off on %', t;
        END IF;
        EXECUTE format('SELECT count(*) FROM %I', t) INTO n;
        IF n <> 1 THEN
            RAISE EXCEPTION 'owner reads % rows from %, expected 1', n, t;
        END IF;
        RAISE NOTICE 'PASS owner reads the seeded row from %', t;
    END LOOP;

    SET ROLE visitor;

    -- Visitor: no rows are readable from any subscriber table.
    FOREACH t IN ARRAY subscriber_tables LOOP
        EXECUTE format('SELECT count(*) FROM %I', t) INTO n;
        IF n <> 0 THEN
            RAISE EXCEPTION 'visitor reads % rows from %, expected 0', n, t;
        END IF;
        RAISE NOTICE 'PASS visitor reads 0 rows from %', t;
    END LOOP;

    -- Visitor: no insert into any subscriber table. A permission or row policy
    -- refusal raises insufficient_privilege; an insert that succeeds fails below.
    denied := FALSE;
    BEGIN
        INSERT INTO users (email, timezone) VALUES ('made-up-visitor@example.test', 'UTC');
    EXCEPTION WHEN insufficient_privilege THEN
        denied := TRUE;
    END;
    IF NOT denied THEN
        RAISE EXCEPTION 'visitor inserted into users';
    END IF;
    RAISE NOTICE 'PASS visitor cannot insert into users';

    denied := FALSE;
    BEGIN
        INSERT INTO user_subscriptions (user_id, study_plan_id) VALUES (uid, plan_id);
    EXCEPTION WHEN insufficient_privilege THEN
        denied := TRUE;
    END;
    IF NOT denied THEN
        RAISE EXCEPTION 'visitor inserted into user_subscriptions';
    END IF;
    RAISE NOTICE 'PASS visitor cannot insert into user_subscriptions';

    denied := FALSE;
    BEGIN
        INSERT INTO user_study_plans (user_id, study_plan_id) VALUES (uid, plan_id);
    EXCEPTION WHEN insufficient_privilege THEN
        denied := TRUE;
    END;
    IF NOT denied THEN
        RAISE EXCEPTION 'visitor inserted into user_study_plans';
    END IF;
    RAISE NOTICE 'PASS visitor cannot insert into user_study_plans';

    denied := FALSE;
    BEGIN
        INSERT INTO user_study_plan_problems (user_id, study_plan_id, problem_id)
        VALUES (uid, plan_id, pid);
    EXCEPTION WHEN insufficient_privilege THEN
        denied := TRUE;
    END;
    IF NOT denied THEN
        RAISE EXCEPTION 'visitor inserted into user_study_plan_problems';
    END IF;
    RAISE NOTICE 'PASS visitor cannot insert into user_study_plan_problems';

    denied := FALSE;
    BEGIN
        INSERT INTO user_seen_problems (user_id, problem_id, status)
        VALUES (uid, pid, 'PROBLEM_SENT');
    EXCEPTION WHEN insufficient_privilege THEN
        denied := TRUE;
    END;
    IF NOT denied THEN
        RAISE EXCEPTION 'visitor inserted into user_seen_problems';
    END IF;
    RAISE NOTICE 'PASS visitor cannot insert into user_seen_problems';

    -- Visitor: no new scheduled job, problem or study plan. The job is a second, switched-on
    -- daily mailing; the last row links the seeded plan and problem, which are not linked yet.
    FOR t, stmt IN VALUES
        ('cron_jobs',
         $sql$INSERT INTO cron_jobs (name, description, schedule, enabled)
              VALUES ('Send Daily Coding Problems', 'Made-up job', '0 0 0 * * ?', TRUE)$sql$),
        ('leetcode.problems',
         $sql$INSERT INTO leetcode.problems (question_id, title, slug, difficulty)
              VALUES (9002, 'Made-up visitor problem', 'made-up-visitor-problem', 'Easy')$sql$),
        ('leetcode.study_plans',
         $sql$INSERT INTO leetcode.study_plans (slug, name, expected_number_of_problems, description)
              VALUES ('made-up-visitor-plan', 'Made-up visitor plan', 1, 'Test data')$sql$),
        ('leetcode.study_plan_problems',
         format('INSERT INTO leetcode.study_plan_problems (study_plan_id, problem_id, category_name)
                 VALUES (%s, %s, %L)', plan_id, pid, 'Made-up category'))
    LOOP
        denied := FALSE;
        BEGIN
            EXECUTE stmt;
        EXCEPTION WHEN insufficient_privilege THEN
            denied := TRUE;
        END;
        IF NOT denied THEN
            RAISE EXCEPTION 'visitor inserted into %', t;
        END IF;
        RAISE NOTICE 'PASS visitor cannot insert into %', t;
    END LOOP;

    RESET ROLE;
END
$$;
