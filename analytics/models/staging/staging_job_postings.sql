WITH source AS
(SELECT
    *
FROM
    {{ source('jobs', 'raw_job_postings') }}
WHERE
    error IS NULL
AND
    job_id IS NOT NULL),

parsed AS
(SELECT
    *,
    -- Take the raw JSON string and convert it into a native Spark Array (a list)
    FROM_JSON(job_extensions_raw, 'ARRAY<STRING>') AS job_extensions
FROM
    source),

cleaned AS
(SELECT
    job_id,
    job_title,
    TRIM(company_name) AS company_name,
    job_location,
    REGEXP_REPLACE(job_via, r'^via\s*', '') AS source_platform,
    job_posted_at,
    
    job_salary,
    
    -- 1. Lower bound of the salary range
    {{ parse_salary('min') }} AS salary_min,

    -- 2. Upper bound of the salary range
    {{ parse_salary('max') }} AS salary_max,

    -- 3. Salary period
    NULLIF(
    TRIM(
    REGEXP_EXTRACT(job_salary, r'an?\s(year|month|week|day|hour)', 1)), '') AS salary_period,

    -- 4. Salary currency
    COALESCE(
    NULLIF(
    TRIM(
    REGEXP_EXTRACT(job_salary, '^([^0-9]+)', 1)), ''), 'USD') AS salary_currency,

    -- 5. Salary salary_avg
    ({{ parse_salary('min') }} + {{ parse_salary('max') }}) / 2 AS salary_avg,

    job_schedule_type,
    job_work_from_home,
    search_time AS searched_at,
    search_date,
    search_term,
    search_location,
    {% set extension_keywords = ['No degree mentioned', 'Paid time off', 'Health insurance', 'Dental insurance'] -%}
    {% for keyword in extension_keywords %}
    ARRAY_CONTAINS(job_extensions, '{{ keyword }}') 
    AS has_{{ clean_text(keyword) }}{{ ',' if not loop.last else '' }}
    {%- endfor %}
FROM
    parsed)

SELECT
    *
FROM
    cleaned