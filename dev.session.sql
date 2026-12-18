-- Inpect raw table schema
DESCRIBE raw.jobs.raw_job_postings;


-- Sanity check: row counts for staging tables
SELECT
    'staging_job_postings' AS table_name,
    COUNT(*) AS row_count
FROM
    dev.default_staging.staging_job_postings

UNION ALL

SELECT
    'staging_job_skills' AS table_name,
    COUNT(*) AS row_count
FROM
    dev.default_staging.staging_job_skills;


-- Verify persisted column descriptions
SELECT
    column_name,
    comment
FROM
    dev.information_schema.columns
WHERE
    table_name IN ('staging_job_postings', 'staging_job_skills');


-- Cleanup: drop old schema and tables
DROP SCHEMA dev.default_staging CASCADE;
DROP VIEW dev.staging.staging_job_postings_current;

-- Validate salary parsing logic
SELECT DISTINCT
    job_salary,
    TRY_CAST(
    REPLACE(
    REGEXP_EXTRACT(
    SPLIT(job_salary, '–')[0], '([0-9][0-9.,]*)', 1), ',', '') AS DECIMAL(15, 2))

    *

    CASE
    UPPER(
    REGEXP_EXTRACT(
    SPLIT(job_salary, '–')[0], '[0-9][0-9.,]*([KkMm])', 1))
    WHEN 'K' THEN 1000
    WHEN 'M' THEN 1000000
    ELSE 1
    END AS salary_min

    ,

    TRY_CAST(
    REPLACE(
    REGEXP_EXTRACT(
    ELEMENT_AT(SPLIT(job_salary, '–'), -1), '([0-9][0-9.,]*)', 1), ',', '') AS DECIMAL(15, 2))

    *

    CASE
    UPPER(
    REGEXP_EXTRACT(
    ELEMENT_AT(SPLIT(job_salary, '–'), -1), '[0-9][0-9.,]*(K|k|M|m)', 1))
    WHEN 'K' THEN 1000
    WHEN 'M' THEN 1000000
    ELSE 1
    END AS salary_max,

    NULLIF(
    TRIM(
    REGEXP_EXTRACT(job_salary, r'an?\s(year|month|week|day|hour)', 1)), '') AS salary_period,

    COALESCE(
    NULLIF(
    TRIM(
    REGEXP_EXTRACT(job_salary, '^([^0-9]+)', 1)), ''), 'USD') AS currency
FROM
    dev.staging.staging_job_postings;


-- Verify fact table grain (row count vs distinct job_id)
SELECT
    COUNT(*) AS row_cnt,
    COUNT(DISTINCT job_id) AS distinct_row_cnt
FROM
    dev.marts.fact_job_postings;


-- Inspect distinct schedule types
SELECT
    DISTINCT job_schedule_type
FROM
    dev.staging.staging_job_postings;


-- Inspect annual USD salaries >= $1M
SELECT
    job_id,
    search_term,
    job_title,
    salary_min,
    salary_max,
    salary_period,
    salary_currency
FROM
    dev.staging.staging_job_postings
WHERE
    salary_period LIKE 'year'
AND
    salary_currency LIKE 'USD'
AND
    (
        salary_min >= 1000000
        OR
        salary_max >= 1000000
    );


-- Check earliest scrape time
SELECT
    searched_at
FROM
    dev.staging.staging_job_postings
ORDER BY
    searched_at
LIMIT 1;


-- Inspect expired historical versions of job postings
SELECT
    job_id,
    job_title,
    salary_min,
    salary_max,
    dbt_valid_from,
    dbt_valid_to
FROM
    dev.snapshots.job_postings_snapshot
WHERE
    dbt_valid_to IS NOT NULL;


-- Snapshot table row count
SELECT
    COUNT(*) AS row_count
FROM
    dev.snapshots.job_postings_snapshot;


-- Rank companies by number of expired (updated) job postings
SELECT
    company_name,
    COUNT(DISTINCT job_id) AS jobs_changed
FROM
    dev.snapshots.job_postings_snapshot
WHERE
    dbt_valid_to IS NOT NULL
GROUP BY
    company_name
ORDER BY
    jobs_changed DESC;


-- Delta history: rows written, source rows, updated, inserted
SELECT
    operation,
    operationMetrics['numOutputRows'] AS num_rows_written,
    operationMetrics['numSourceRows'] AS num_source_rows,
    operationMetrics['numTargetRowsUpdated'] AS num_rows_updated,
    operationMetrics['numTargetRowsInserted'] AS num_rows_inserted
FROM 
    (DESCRIBE HISTORY dev.marts.fact_job_postings)
WHERE
    operation IN ('CREATE OR REPLACE TABLE AS SELECT', 'MERGE')
ORDER BY
    version DESC;


-- - Simulate an incremental update: remove a day's rows so the next run re-merges them
DELETE FROM dev.marts.fact_job_postings
WHERE search_date = '2026-06-29';


-- Compare total rows vs. distinct (job_id, skill_id) pairs in bridge_job_skills
-- A reduction in the distinct count indicates duplicate (job_id, skill_id) pairs.
-- This can happen when the same skill appears in different text formats (e.g. casing,
-- whitespace) but maps to the same skill_id.
SELECT
    COUNT(*) AS row_count
FROM
    dev.marts.bridge_job_skills;

SELECT
    COUNT(*) AS distinct_row_count
FROM
    (SELECT DISTINCT
        job_id,
        skill_id
    FROM
        dev.marts.bridge_job_skills);