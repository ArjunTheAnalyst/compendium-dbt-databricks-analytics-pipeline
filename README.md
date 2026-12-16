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