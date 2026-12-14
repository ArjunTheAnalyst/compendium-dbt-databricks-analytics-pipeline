DESCRIBE raw.jobs.raw_job_postings;

-- Sanity check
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

-- Check descriptions
SELECT
    column_name,
    comment
FROM
    dev.information_schema.columns
WHERE
    table_name IN ('staging_job_postings', 'staging_job_skills');

-- Drop schema and corresponding tables after generate_schema_name macro
DROP SCHEMA dev.default_staging CASCADE;