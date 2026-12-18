WITH job_postings AS
(SELECT
    job_id,
    salary_avg
FROM
    {{ ref('fact_job_postings') }}
WHERE
    salary_currency LIKE 'USD'
AND
    salary_period LIKE 'year'
AND
    salary_avg IS NOT NULL),

bridge AS
(SELECT DISTINCT
    job_id,
    skill_id
FROM
    {{ ref('bridge_job_skills') }}),

job_skills AS
(SELECT
    skill_id,
    display_name,
    category
FROM
    {{ ref('dim_skills') }})

SELECT
    bridge.skill_id,
    job_skills.display_name AS skill_name,
    job_skills.category,
    ROUND(AVG(job_postings.salary_avg), 0) AS salary_year_avg,
    COUNT(DISTINCT job_postings.job_id) AS salaried_postings -- redundant but safe
FROM
    job_postings
INNER JOIN
    bridge
ON
    job_postings.job_id = bridge.job_id
INNER JOIN
    job_skills
ON
    bridge.skill_id = job_skills.skill_id
GROUP BY
    bridge.skill_id,
    job_skills.display_name,
    job_skills.category
ORDER BY
    salary_year_avg DESC