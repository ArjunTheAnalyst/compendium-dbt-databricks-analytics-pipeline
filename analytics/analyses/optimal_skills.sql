WITH job_postings AS
(SELECT
    job_id,
    CASE 
    WHEN 
        salary_period LIKE 'year' 
        AND 
        salary_currency LIKE 'USD' 
    THEN salary_avg 
    ELSE NULL 
    END AS salary_avg_usd
-- CASE over WHERE: keeps all jobs for the demand_percentage denominator while restricting AVG() to USD/yearly salaries
FROM
    {{ ref('fact_job_postings') }}),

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
    -- bridge.skill_id,
    job_skills.display_name,
    job_skills.category,
    COUNT(DISTINCT job_postings.job_id) AS demand_count,
    (COUNT(DISTINCT job_postings.job_id) / (SELECT COUNT(DISTINCT job_id) FROM job_postings)) * 100 AS demand_percentage,
    ROUND(AVG(job_postings.salary_avg_usd), 0) AS salary_year_avg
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
HAVING
    COUNT(DISTINCT job_postings.job_id) >= 100
AND
    AVG(job_postings.salary_avg_usd) IS NOT NULL
ORDER BY
    salary_year_avg DESC,
    demand_percentage DESC