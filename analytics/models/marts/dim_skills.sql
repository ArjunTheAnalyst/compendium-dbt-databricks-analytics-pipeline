WITH skill_observations AS
(SELECT
    *
FROM
    {{ ref('intermediate_skill_observations') }}),

skill_category AS
(SELECT
    *
FROM
    {{ ref('skill_categories') }})

SELECT
    skill_observations.skill_id,
    skill_category.display_name,
    skill_category.category,
    skill_category.subcategory,
    job_postings_count
FROM
    skill_observations
LEFT JOIN
    skill_category
ON
   skill_observations.skill_id = skill_category.skill_id