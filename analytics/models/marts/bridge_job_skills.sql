WITH job_postings AS
(SELECT
    *
FROM
    {{ ref('fact_job_postings') }}),

job_skills AS
(SELECT
    *
FROM
    {{ ref('staging_job_skills') }})

SELECT
    job_postings.job_id,
    job_skills.skill_id,
    job_skills.skill_keyword
FROM
    job_postings
INNER JOIN
    job_skills
ON
    job_postings.job_id = job_skills.job_id