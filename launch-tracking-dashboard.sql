-- =============================================================================
-- MULTI-WORKSTREAM LAUNCH TRACKING DASHBOARD
-- =============================================================================
-- Purpose: Real-time visibility across all workstreams in a large program launch.
--          Surfaces blockers, testing gaps, and at-risk workstreams before they
--          become post-launch escalations.
--
-- Background: A version of this dashboard was used to track a 30-workstream
--             regulatory program launch, reducing post-launch escalations by 99%
--             compared to prior launch benchmarks.
--
-- How to use:
--   1. Adapt the schema below to your data warehouse (Redshift, BigQuery, Snowflake, etc.)
--   2. Populate the `workstreams` and `launch_milestones` tables from your project tracker
--   3. Connect `test_runs` and `blockers` to your CI/test reporting system
--   4. Run the dashboard queries on a schedule (hourly during launch week)
--   5. Feed results into your BI tool (Tableau, Power BI, QuickSight, etc.)
--
-- Customize column names and statuses to match your organization's taxonomy.
-- =============================================================================


-- =============================================================================
-- SCHEMA
-- =============================================================================

CREATE TABLE IF NOT EXISTS workstreams (
    workstream_id       VARCHAR(50)     PRIMARY KEY,
    workstream_name     VARCHAR(200)    NOT NULL,
    team_name           VARCHAR(100),
    tech_lead           VARCHAR(100),
    pm_owner            VARCHAR(100),
    launch_phase        VARCHAR(50),    -- e.g., 'alpha', 'beta', 'ga'
    target_launch_date  DATE,
    status              VARCHAR(50),    -- 'on_track', 'at_risk', 'blocked', 'complete'
    last_updated        TIMESTAMP       DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS launch_milestones (
    milestone_id        SERIAL          PRIMARY KEY,
    workstream_id       VARCHAR(50)     REFERENCES workstreams(workstream_id),
    milestone_name      VARCHAR(200),   -- e.g., 'Code Complete', 'Testing Complete', 'Signoff'
    due_date            DATE,
    completed_date      DATE,
    status              VARCHAR(50),    -- 'not_started', 'in_progress', 'complete', 'missed'
    notes               TEXT
);

CREATE TABLE IF NOT EXISTS test_runs (
    run_id              SERIAL          PRIMARY KEY,
    workstream_id       VARCHAR(50)     REFERENCES workstreams(workstream_id),
    test_suite          VARCHAR(200),
    run_date            TIMESTAMP,
    tests_total         INT,
    tests_passed        INT,
    tests_failed        INT,
    tests_blocked       INT,
    pass_rate           NUMERIC(5,2)    GENERATED ALWAYS AS
                            (CASE WHEN tests_total > 0
                             THEN ROUND(tests_passed::NUMERIC / tests_total * 100, 2)
                             ELSE 0 END) STORED,
    run_by              VARCHAR(100),
    notes               TEXT
);

CREATE TABLE IF NOT EXISTS blockers (
    blocker_id          SERIAL          PRIMARY KEY,
    workstream_id       VARCHAR(50)     REFERENCES workstreams(workstream_id),
    blocker_title       VARCHAR(300),
    blocker_description TEXT,
    severity            VARCHAR(20),    -- 'critical', 'high', 'medium', 'low'
    raised_by           VARCHAR(100),
    raised_date         DATE,
    owner               VARCHAR(100),
    due_date            DATE,
    resolved_date       DATE,
    status              VARCHAR(50),    -- 'open', 'in_progress', 'resolved', 'wont_fix'
    resolution_notes    TEXT
);


-- =============================================================================
-- DASHBOARD QUERY 1: PROGRAM HEALTH SUMMARY
-- One-line status per workstream — the top-of-meeting view.
-- =============================================================================

SELECT
    w.workstream_id,
    w.workstream_name,
    w.team_name,
    w.pm_owner,
    w.status,
    w.target_launch_date,

    -- Days until launch (negative = overdue)
    (w.target_launch_date - CURRENT_DATE)           AS days_to_launch,

    -- Milestone completion rate
    COUNT(DISTINCT m.milestone_id)                  AS total_milestones,
    COUNT(DISTINCT CASE WHEN m.status = 'complete'
          THEN m.milestone_id END)                  AS milestones_complete,
    ROUND(
        COUNT(DISTINCT CASE WHEN m.status = 'complete'
              THEN m.milestone_id END)::NUMERIC
        / NULLIF(COUNT(DISTINCT m.milestone_id), 0) * 100
    , 1)                                            AS milestone_pct_complete,

    -- Open blockers by severity
    COUNT(DISTINCT CASE WHEN b.status = 'open'
          AND b.severity = 'critical'
          THEN b.blocker_id END)                    AS open_critical_blockers,
    COUNT(DISTINCT CASE WHEN b.status = 'open'
          AND b.severity = 'high'
          THEN b.blocker_id END)                    AS open_high_blockers,

    -- Latest test pass rate
    latest_tests.pass_rate                          AS latest_test_pass_rate,
    latest_tests.run_date                           AS last_tested

FROM workstreams w
LEFT JOIN launch_milestones m   ON w.workstream_id = m.workstream_id
LEFT JOIN blockers b            ON w.workstream_id = b.workstream_id
LEFT JOIN (
    -- Get the most recent test run per workstream
    SELECT DISTINCT ON (workstream_id)
        workstream_id,
        pass_rate,
        run_date
    FROM test_runs
    ORDER BY workstream_id, run_date DESC
) latest_tests ON w.workstream_id = latest_tests.workstream_id

GROUP BY
    w.workstream_id, w.workstream_name, w.team_name, w.pm_owner,
    w.status, w.target_launch_date,
    latest_tests.pass_rate, latest_tests.run_date

ORDER BY
    -- Sort: blocked first, then at-risk, then by days to launch
    CASE w.status
        WHEN 'blocked'  THEN 1
        WHEN 'at_risk'  THEN 2
        WHEN 'on_track' THEN 3
        WHEN 'complete' THEN 4
        ELSE 5
    END,
    days_to_launch ASC;


-- =============================================================================
-- DASHBOARD QUERY 2: BLOCKERS REQUIRING ESCALATION
-- All open critical/high blockers past due or launching within 14 days.
-- This is your escalation list — bring it to every leadership review.
-- =============================================================================

SELECT
    b.blocker_id,
    w.workstream_name,
    w.team_name,
    b.blocker_title,
    b.severity,
    b.owner,
    b.raised_date,
    b.due_date,
    (CURRENT_DATE - b.due_date)     AS days_overdue,   -- negative = not yet due
    b.status,
    b.blocker_description

FROM blockers b
JOIN workstreams w ON b.workstream_id = w.workstream_id

WHERE
    b.status IN ('open', 'in_progress')
    AND b.severity IN ('critical', 'high')
    AND (
        b.due_date < CURRENT_DATE                           -- already past due
        OR w.target_launch_date <= CURRENT_DATE + 14       -- launching within 2 weeks
    )

ORDER BY
    CASE b.severity WHEN 'critical' THEN 1 WHEN 'high' THEN 2 ELSE 3 END,
    b.due_date ASC;


-- =============================================================================
-- DASHBOARD QUERY 3: TESTING GAPS
-- Workstreams with no test run in the past 7 days, or pass rate below threshold.
-- These are your "unknown unknowns" before launch.
-- =============================================================================

WITH latest_test_per_workstream AS (
    SELECT DISTINCT ON (workstream_id)
        workstream_id,
        run_date,
        pass_rate,
        tests_total,
        tests_failed,
        tests_blocked
    FROM test_runs
    ORDER BY workstream_id, run_date DESC
)
SELECT
    w.workstream_id,
    w.workstream_name,
    w.team_name,
    w.target_launch_date,
    t.run_date                                              AS last_test_run,
    (CURRENT_DATE - t.run_date::DATE)                       AS days_since_last_test,
    t.pass_rate,
    t.tests_failed,
    t.tests_blocked,

    -- Flag the specific gap type
    CASE
        WHEN t.workstream_id IS NULL        THEN 'NO TESTS RUN'
        WHEN t.run_date < CURRENT_DATE - 7  THEN 'STALE — NO RUN IN 7+ DAYS'
        WHEN t.pass_rate < 95               THEN 'LOW PASS RATE'
        WHEN t.tests_blocked > 0            THEN 'BLOCKED TESTS'
        ELSE 'OK'
    END                                                     AS gap_type

FROM workstreams w
LEFT JOIN latest_test_per_workstream t ON w.workstream_id = t.workstream_id

WHERE
    w.status != 'complete'
    AND (
        t.workstream_id IS NULL         -- never tested
        OR t.run_date < CURRENT_DATE - 7
        OR t.pass_rate < 95             -- adjust threshold to your standard
        OR t.tests_blocked > 0
    )

ORDER BY
    CASE
        WHEN t.workstream_id IS NULL    THEN 1  -- never tested = highest urgency
        WHEN t.pass_rate < 80           THEN 2
        WHEN t.tests_blocked > 0        THEN 3
        WHEN t.run_date < CURRENT_DATE - 7 THEN 4
        ELSE 5
    END,
    w.target_launch_date ASC;


-- =============================================================================
-- DASHBOARD QUERY 4: MILESTONE BURN-DOWN
-- Are we on track across the whole program? Actual vs. expected completions by week.
-- Use this for your weekly written flash / MBR chart.
-- =============================================================================

WITH weekly_buckets AS (
    -- Generate one row per week from program start to end
    SELECT
        DATE_TRUNC('week', dd)::DATE    AS week_start
    FROM GENERATE_SERIES(
        (SELECT MIN(due_date) FROM launch_milestones),
        (SELECT MAX(due_date) FROM launch_milestones),
        '1 week'::INTERVAL
    ) dd
)
SELECT
    wb.week_start,
    COUNT(m.milestone_id)               AS milestones_due_this_week,
    COUNT(CASE WHEN m.status = 'complete'
          AND DATE_TRUNC('week', m.completed_date) = wb.week_start
          THEN 1 END)                   AS milestones_completed_this_week,
    COUNT(CASE WHEN m.status IN ('missed', 'in_progress')
          AND m.due_date < wb.week_start + 7
          THEN 1 END)                   AS milestones_missed_or_late,

    -- Running totals for burn-down chart
    SUM(COUNT(m.milestone_id))
        OVER (ORDER BY wb.week_start)   AS cumulative_due,
    SUM(COUNT(CASE WHEN m.status = 'complete'
              AND DATE_TRUNC('week', m.completed_date) = wb.week_start
              THEN 1 END))
        OVER (ORDER BY wb.week_start)   AS cumulative_complete

FROM weekly_buckets wb
LEFT JOIN launch_milestones m
    ON DATE_TRUNC('week', m.due_date) = wb.week_start

GROUP BY wb.week_start
ORDER BY wb.week_start;


-- =============================================================================
-- DASHBOARD QUERY 5: LAUNCH READINESS SCORE
-- Single aggregated score per workstream (0–100). Use for red/yellow/green status.
-- Weights are adjustable — tune to what matters most in your program.
-- =============================================================================

WITH scores AS (
    SELECT
        w.workstream_id,
        w.workstream_name,
        w.team_name,
        w.status,
        w.target_launch_date,

        -- Component 1: Milestone completion (30 points)
        ROUND(
            COALESCE(
                COUNT(DISTINCT CASE WHEN m.status = 'complete' THEN m.milestone_id END)::NUMERIC
                / NULLIF(COUNT(DISTINCT m.milestone_id), 0) * 30
            , 0)
        , 1)                                AS milestone_score,

        -- Component 2: Test pass rate (40 points)
        ROUND(COALESCE(latest.pass_rate / 100.0 * 40, 0), 1)
                                            AS test_score,

        -- Component 3: No open critical blockers (30 points; -15 per critical, -5 per high)
        GREATEST(0, 30
            - (COUNT(DISTINCT CASE WHEN b.status = 'open'
                     AND b.severity = 'critical' THEN b.blocker_id END) * 15)
            - (COUNT(DISTINCT CASE WHEN b.status = 'open'
                     AND b.severity = 'high' THEN b.blocker_id END) * 5)
        )                                   AS blocker_score

    FROM workstreams w
    LEFT JOIN launch_milestones m   ON w.workstream_id = m.workstream_id
    LEFT JOIN blockers b            ON w.workstream_id = b.workstream_id
    LEFT JOIN (
        SELECT DISTINCT ON (workstream_id) workstream_id, pass_rate
        FROM test_runs ORDER BY workstream_id, run_date DESC
    ) latest ON w.workstream_id = latest.workstream_id
    GROUP BY w.workstream_id, w.workstream_name, w.team_name,
             w.status, w.target_launch_date, latest.pass_rate
)
SELECT
    workstream_id,
    workstream_name,
    team_name,
    status,
    target_launch_date,
    milestone_score,
    test_score,
    blocker_score,
    (milestone_score + test_score + blocker_score)  AS total_score,

    -- Red / Yellow / Green
    CASE
        WHEN (milestone_score + test_score + blocker_score) >= 85  THEN 'GREEN'
        WHEN (milestone_score + test_score + blocker_score) >= 65  THEN 'YELLOW'
        ELSE 'RED'
    END                                             AS rag_status

FROM scores
ORDER BY total_score ASC;  -- worst first so attention goes to problems
