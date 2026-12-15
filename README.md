# healthcare-data-pipeline

![CI](https://github.com/zacharytwallace/healthcare-data-pipeline/actions/workflows/ci.yml/badge.svg)

An end-to-end healthcare analytics pipeline built on synthetic patient records from [Synthea](https://github.com/synthetichealth/synthea). The same dbt models run locally on DuckDB and in the cloud on Databricks (Unity Catalog, serverless SQL warehouse).

```mermaid
flowchart LR
    A[Synthea<br/>synthetic patients] -->|CSV| B[(Raw<br/>external CSV sources)]
    B --> C[dbt staging<br/>typed, renamed, PII dropped]
    C --> D[dbt marts<br/>fct_encounters, dim_patients]
    D --> E[Databricks AI/BI<br/>dashboard]
    C -. tests .-> T{{dbt data tests}}
    D -. tests .-> T
    G[GitHub Actions] -->|every push| T
```

## Run it

Requires Java 17+ and [uv](https://docs.astral.sh/uv/).

```bash
uv sync

# Generate 1,000 Georgia patients (seeded, so the output is reproducible), about 15 seconds
mkdir -p tools && curl -L -o tools/synthea.jar \
  https://github.com/synthetichealth/synthea/releases/download/master-branch-latest/synthea-with-dependencies.jar
java -jar tools/synthea.jar -p 1000 -s 42 -cs 42 -r 20261213 \
  --exporter.csv.export=true --exporter.fhir.export=false \
  --exporter.hospital.fhir.export=false --exporter.practitioner.fhir.export=false \
  --exporter.baseDirectory=data/synthea Georgia

uv run dbt build --profiles-dir .
```

No time to generate? `SYNTHEA_DIR=data/sample uv run dbt build --profiles-dir .` runs on the 33-patient sample committed in `data/sample/`, which is also what CI uses.

### On Databricks

Raw CSVs land in a Unity Catalog volume and `ingest_bronze.sql` turns them into bronze tables in `workspace.synthea`; dbt builds the staging views (silver) and marts (gold) in `workspace.healthcare`. Auth is browser OAuth, so there is no token to manage. Edit `host` and `http_path` in `profiles.yml` (and `HOST`, `WAREHOUSE_ID` in `load_bronze.py`) to point at your own workspace.

```bash
SYNTHEA_DIR=data/sample uv run python load_bronze.py
uv run dbt build --profiles-dir . --target databricks
```

### Scheduled job

`databricks.yml` is a Databricks Asset Bundle that deploys a daily job (6 AM Eastern): `ingest_bronze` rebuilds the bronze tables from the volume, then `dbt_build` runs every model and test on the SQL warehouse. If ingest fails, dbt never runs; if a dbt test fails, everything downstream of that model is skipped and the run fails and emails the owner. Landing new CSVs stays a laptop step (`load_bronze.py`), the way an upstream system would drop files into cloud storage.

```bash
databricks bundle deploy
databricks bundle run healthcare_pipeline
```

## Dashboard

A Databricks AI/BI dashboard on the marts, covering January 2017 through the last full month (1,041 patients, 45K encounters, $146M in claims).

![Dashboard overview: KPIs, claims by payer, average cost by encounter type](docs/dashboard-overview.png)
![Dashboard trends: encounters per month by class, living patients by age](docs/dashboard-trends.png)

What it shows:

- Inpatient stays average about $19.7K each, 16 times a wellness visit, yet they are only 7% of total claims. Volume wins: ambulatory visits average $4.1K but account for 71% of spend.
- Uninsured patients paid all $13.6M of their claims out of pocket; Medicaid patients paid $0.2M of $12.4M.
- Medicare is the largest payer by a wide margin.
- The spring 2021 spike in outpatient visits is the COVID-19 vaccine rollout: outpatient visits peaked at 271 in April 2021 (about 40 in a typical month), driven by vaccine-administration encounters that did not exist in 2019; the immunization records show 833 Pfizer, Moderna and J&J doses between February and June. Synthea models the vaccine campaign but no COVID diagnoses.

[Live dashboard](https://dbc-309a27fe-3ec4.cloud.databricks.com/dashboardsv3/01f1f81e0dc11491838ed1767f8a0221/published?o=7474655541672592) (requires access to the Databricks workspace).

## Models

| Layer | Model | Grain |
|---|---|---|
| staging | `stg_synthea__patients` | patient. SSN, license, passport, names, street address and coordinates are dropped here. |
| staging | `stg_synthea__encounters` | encounter |
| staging | `stg_synthea__conditions` | condition diagnosis |
| staging | `stg_synthea__payers`, `stg_synthea__organizations` | payer, organization |
| mart | `fct_encounters` | encounter, with duration, payer, organization and patient out-of-pocket cost |
| mart | `dim_patients` | patient, with age, deceased flag and lifetime utilization |

## Tests

24 dbt data tests and a unit test: unique and not-null keys, foreign keys between encounters, patients, payers and organizations, accepted values for gender and encounter class, and a custom `non_negative` test on costs, durations and ages. The unit test pins down the age calculation on birthdays, the day after a Dec 31 birth and a Feb 29 birth. CI runs `dbt build` on every push, so a failing test fails the build.

## Roadmap

- [x] Synthea generation, dbt staging and marts on DuckDB, tests, CI
- [x] Bronze load into Databricks Unity Catalog, same dbt models on a serverless SQL warehouse
- [x] Databricks AI/BI dashboard on the marts
- [x] Daily Databricks job (ingest, then dbt build) defined as code in an Asset Bundle

## Future work

- **Claims.** Synthea also writes `claims.csv` (about 115K claims) and `claims_transactions.csv` (about 1.3M line-level charges, payments and adjustments), which this pipeline doesn't use yet. Modeling them would add the payer view: claim lifecycle, primary versus secondary insurance, denials and adjustments.
- **Incremental loads.** Every run rebuilds the bronze tables from scratch. With continuously arriving files, Auto Loader ingestion and incremental dbt models would process only what's new.
- **A richer star schema.** Add `dim_payer`, `dim_organization` and `dim_date` around the encounter and claim facts.
