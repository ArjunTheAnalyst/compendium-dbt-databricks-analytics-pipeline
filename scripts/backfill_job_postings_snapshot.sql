-- BACKFILL: Simulate a year's worth of `dbt snapshot` runs in one query
-- RATIONALE: Replaces N daily `dbt snapshot` runs with a single historical simulation query

-- PARTITIONING DIFFERENCE:
--      - Live `dbt snapshot`: partitions by `job_id` only (runs once per day)
--      - This backfill: partitions by `job_id`, `search_date` to recreate that once-per-day cadence by keeping the latest scrape per job per day


CREATE OR REPLACE TABLE dev.snapshots.job_postings_snapshot AS

-- Rank scrapes per job per day in order to keep the latest one
WITH deduplicated AS
(SELECT
    *,
    ROW_NUMBER() OVER(PARTITION BY job_id, search_date ORDER BY searched_at DESC) AS RN
FROM
    dev.staging.staging_job_postings),
    
-- STEP 1: Keep only the latest scrape per job per day
latest_daily_scrape AS
(SELECT
    * EXCEPT(RN)
FROM
    deduplicated
WHERE
    RN = 1),

-- STEP 2: Hash the 13 watched columns into a single footprint
row_fingerprints AS
(SELECT
    *,
    MD5(
    -- Replace NULLs with `~` to prevent concatenation from breaking
    CONCAT_WS('||',
        COALESCE(job_title, '~'),
        COALESCE(company_name, '~'),
        COALESCE(job_location, '~'),
        COALESCE(job_schedule_type, '~'),
        COALESCE(CAST(job_work_from_home AS STRING), '~'),
        COALESCE(CAST(salary_min AS STRING), '~'),
        COALESCE(CAST(salary_max AS STRING), '~'),
        COALESCE(salary_period, '~'),
        COALESCE(salary_currency, '~'),
        COALESCE(CAST(has_health_insurance AS STRING), '~'),
        COALESCE(CAST(has_dental_insurance AS STRING), '~'),
        COALESCE(CAST(has_paid_time_off AS STRING), '~'),
        COALESCE(CAST(has_no_degree_mentioned AS STRING), '~'))) AS row_hash
FROM
    latest_daily_scrape),

-- STEP 3: Fetch previous version's fingerprint for comparison
compared_to_previous AS
(SELECT
    *,
    LAG(row_hash) OVER(PARTITION BY job_id ORDER BY searched_at) AS previous_row_hash
FROM
    row_fingerprints),

-- STEP 4: Keep only the first version (`previous_row_hash` IS NULL) or rows where any tracked column actually changed
changed_versions AS
(SELECT
    *
FROM
    compared_to_previous
WHERE
    previous_row_hash IS NULL
OR
    row_hash <> previous_row_hash)


-- STEP 5: Format output as SCD Type 2 columns
SELECT
    * EXCEPT(row_hash, previous_row_hash),

    -- Unique identifier for this version
    MD5(CONCAT_WS('|', job_id, CAST(searched_at AS STRING))) as dbt_scd_id,

    -- Timestamp of when this version was recorded
    searched_at AS dbt_updated_at,

    -- When this version became active
    searched_at AS dbt_valid_from,

    -- When this version expired
    -- Looks ahead to the next change for the same job; NULL means this is the active version
    LEAD(searched_at) OVER(PARTITION BY job_id ORDER BY searched_at) AS dbt_valid_to
FROM
    changed_versions;

-- P.S: Run once manually per environment (dev/prod) before the first dbt snapshot