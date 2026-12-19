## 🧱 Medallion Architecture & Layers

* **Staging:** Cleans raw data 1:1.
* **Intermediate:** Joins and deduplicates data into reusable logic.
* **Marts:** Delivers aggregated, business-ready tables for dashboards.

---

## 🛠️ Essential dbt Commands

### Previewing Data
```
dbt show --inline "SELECT COUNT(*) FROM raw.jobs.raw_job_postings"
```
## List Project Resources
```
dbt ls
```

## Using Variables
### Pass runtime variables to models using the `--vars` flag:
```
dbt show --select in_demand_skills --vars 'job_title: Data Analyst'
```

### 📁 Special Folders
`analyses/`<br>
The `analyses/` folder is for exploratory queries. It is compiled via `dbt compile` and previewed via `dbt show`.
However, it is ignored by `dbt build` and `dbt run`.

`seeds/`<br>
Seeds are small, static CSV lookup tables (e.g., skill taxonomies, category mappings) that are version-controlled alongside your code.

## dbt Unit Test
A `dbt unit test` feeds a small set of mock input rows into the model to verify that the SQL logic produces the exact expected output—catching bugs before it ever touches the real data.
```
dbt test --select test_parse_salary_shape
```

## Ephemeral
Ephemeral models are not materialized as tables or views. Their SQL logic is injected as a CTE into downstream models, and the physical table is created by whichever downstream model references it.

## SCD Type 2 (Slowly Changing Dimension)
SCD Type 2 tracks historical changes by adding a new row for every updated version of a record. Using the `check` strategy, dbt monitors the columns listed in `check_cols`; when any value changes, it expires the old row and inserts a new one.

`dbt_valid_from` and `dbt_valid_to` mark when each version was active; `dbt_valid_to IS NULL` identifies the current record.

```
dbt snapshot --vars 'as_of: 2025-07-01'
```

### Backfill vs. Native dbt Snapshot
- The backfill query is fully independent—it must be run manually once to build the snapshot table directly from `staging_job_postings`.
- By contrast, `snapshots.yml` and the ephemeral model (`staging_job_postings_current`) are connected and work together for dbt's native snapshot runs going forward.

## Incremental Model (`fact_job_postings`)
```
{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'job_id'
    )
}}
```
## How it works
- **First run (full load):** `is_incremental()` is `False`, so all deduplicated staging rows are written.
- **Subsequent runs (incremental merge):** `is_incremental()` is `True`, adding:
    
    ```
    {% if is_incremental() %}
    AND search_date > (SELECT MAX(search_date) FROM {{ this }})
    {% endif %}
    ```
Only rows with a newer `search_date` than the ones already loaded are merged into the table on `job_id` (update if matched, insert if new).

### Full Refresh
To rebuild the incremental model from scratch (drops and recreates the table):
```
dbt run --full-refresh --select fact_job_postings
```

### Run in Production
```
dbt build --target prod
```

### [GitHub Pages](https://arjuntheanalyst.github.io/compendium-dbt-databricks-analytics-pipeline/)