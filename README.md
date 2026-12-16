Staging cleans raw data 1:1, Intermediate joins and deduplicates it into reusable logic, and Marts delivers aggregated, business-ready tables for dashboards.

dbt show --inline "SELECT COUNT(*) FROM raw.jobs.raw_job_postings"

dbt ls to list all resources

The analyses/ folder is for exploratory queries. 
It is compiled via `dbt compile` and previewed via `dbt show`; 
however, it is ignored by `dbt build` and `dbt run`

Seeds = small, static CSV lookup tables

for when variable used
dbt show --select in_demand_skills --vars 'job_title: Data Analyst'