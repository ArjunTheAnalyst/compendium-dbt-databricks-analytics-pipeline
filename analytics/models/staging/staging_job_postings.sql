WITH source AS
(SELECT
    *
FROM
    {{ source('jobs', 'raw_job_postings') }}
WHERE
    error IS NULL),

cleaned AS
(SELECT
    job_id,
    job_title,
    TRIM(company_name) AS company_name,
    job_location,
    REGEXP_REPLACE(job_via, r'^via\s*', '') AS source_platform,
    job_posted_at,
    job_salary,
    job_schedule_type,
    job_work_from_home,
    -- job_extensions_raw,
    search_time AS searched_at,
    search_date,
    search_term,
    search_location,

    {% set extension_keywords = ['No degree mentioned', 'Paid time off', 'Health insurance', 'Dental insurance'] -%}
    {% for keyword in extension_keywords -%}
    ARRAY_CONTAINS(
    -- Take the raw JSON string and convert it into a native Spark Array (a list)
    FROM_JSON(job_extensions_raw, 'ARRAY<STRING>'),
    '{{ keyword }}') AS has_{{ keyword | lower | replace(" ", "_") }}{{ ',' if not loop.last else '' }}
    {% endfor %}
FROM
    source)

SELECT
    *
FROM
    cleaned