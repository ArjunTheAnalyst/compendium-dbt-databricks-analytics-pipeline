WITH job_postings AS
(SELECT
    *
FROM
    {{ ref('fact_job_postings') }}
WHERE
    {% if var('job_title', None) %}
    search_term = "{{ var('job_title') }}"
    {% endif %}),

bridge AS
(SELECT
    *
FROM
    {{ ref('bridge_job_skills') }}),

job_skills AS
(SELECT
    *
FROM
    {{ ref('dim_skills') }})

SELECT
    job_skills.display_name,
    job_skills.category,
    COUNT(DISTINCT job_postings.job_id) AS demand_count,
    ROUND(
    COUNT(DISTINCT job_postings.job_id) / (SELECT COUNT(DISTINCT job_id) FROM job_postings) * 100, 1)
    AS demand_percentage_proportion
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
    job_skills.display_name,
    job_skills.category
ORDER BY
    demand_percentage_proportion DESC