{% set roles = ['data analyst', 'data scientist', 'data engineer'] -%}
{% for role in roles -%}
SELECT
    search_term,
    COUNT(*) AS job_postings_count
FROM
    {{ ref('staging_job_postings') }}
WHERE
    search_term = '{{ role | title }}'
GROUP BY
    search_term
{{ 'UNION ALL' if not loop.last else ''}}
{% endfor -%}

SELECT '{{ "data analyst" | upper | replace(" ", "_") }}' AS formatted_string;

{% set number = 69 -%}
{{ 'even_number' if number % 2 == 0 else 'odd_number' }}