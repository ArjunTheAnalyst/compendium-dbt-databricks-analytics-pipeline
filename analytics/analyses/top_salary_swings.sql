SELECT
    -- job_id,
    job_title,
    company_name,
    MIN(salary_max) AS lowest_posted,
    MAX(salary_max) AS highest_posted,
    MAX(salary_max) - MIN(salary_max) AS salary_swing
FROM
    {{ ref('job_postings_snapshot') }}
WHERE
    salary_currency LIKE 'USD'
GROUP BY -- per job grain
    job_id,
    job_title,
    company_name
ORDER BY
    salary_swing DESC
LIMIT 10