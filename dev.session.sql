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