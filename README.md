dbt show --inline "SELECT COUNT(*) FROM raw.jobs.raw_job_postings"

dbt ls to list all resources

The analyses/ folder is for exploratory queries. 
It is compiled via `dbt compile` and previewed via `dbt show`; 
however, it is ignored by `dbt build` and `dbt run`
