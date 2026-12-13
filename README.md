# healthcare-data-pipeline

![CI](https://github.com/GoldenJacket/healthcare-data-pipeline/actions/workflows/ci.yml/badge.svg)

An end-to-end healthcare analytics pipeline built on synthetic patient records from [Synthea](https://github.com/synthetichealth/synthea). It runs locally on DuckDB today; Microsoft Fabric and Power BI are next.

```mermaid
flowchart LR
    A[Synthea<br/>synthetic patients] -->|CSV| B[(Raw<br/>external CSV sources)]
    B --> C[dbt staging<br/>typed, renamed, PII dropped]
    C --> D[dbt marts<br/>fct_encounters, dim_patients]
    D --> E[Power BI<br/>planned]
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

24 dbt data tests: unique and not-null keys, foreign keys between encounters, patients, payers and organizations, accepted values for gender and encounter class, and a custom `non_negative` test on costs, durations and ages. CI runs `dbt build` on every push, so a failing test fails the build.

## Roadmap

- [x] Synthea generation, dbt staging and marts on DuckDB, tests, CI
- [ ] Land raw data in a Microsoft Fabric lakehouse and run dbt against it
- [ ] Power BI report on the marts
