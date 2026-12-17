{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'job_id'
    )
}}

WITH job_postings AS
(SELECT
    *
FROM
    {{ ref('staging_job_postings') }}),

deduplicated AS
(SELECT
    job_id,
    job_title,
    search_term,
    company_name,
    job_location,
    source_platform,
    job_schedule_type,
    job_work_from_home,
    search_date,
    salary_min,
    salary_max,
    salary_avg,
    salary_period,
    salary_currency,
    has_health_insurance,
    has_dental_insurance,
    has_paid_time_off,
    has_no_degree_mentioned,
    ROW_NUMBER() OVER(PARTITION BY job_id ORDER BY searched_at DESC) AS RN
FROM
    job_postings)

SELECT
    * EXCEPT(RN)
FROM
    deduplicated
WHERE
    RN = 1 -- Keep only the latest `job_id` record to satisfy the unique test
{% if is_incremental() %}
AND
    search_date > (SELECT MAX(search_date) FROM {{ this }})
{% endif %}