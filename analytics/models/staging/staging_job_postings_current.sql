{{ config(materialized = 'ephemeral') }}

WITH deduplicated AS
(SELECT
    *,
    ROW_NUMBER() OVER(PARTITION BY job_id ORDER BY searched_at DESC) AS RN
FROM
    {{ ref('staging_job_postings') }}
{% if var('as_of', None) %}
WHERE
    search_date <= CAST("{{ var('as_of') }}" AS DATE)
{% endif -%})

SELECT
    * EXCEPT(RN)
FROM
    deduplicated
WHERE
    RN = 1