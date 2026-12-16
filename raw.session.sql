-- Job postings count by search role
SELECT
    search_term AS role,
    COUNT(*) AS job_postings_count
FROM
    raw.jobs.raw_job_postings
GROUP BY
    search_term
ORDER BY
    job_postings_count DESC;