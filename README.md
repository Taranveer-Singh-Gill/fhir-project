# HL7 FHIR End-to-End Data Engineering Pipeline

An end-to-end healthcare data engineering pipeline that ingests synthetic **HL7 FHIR R4** healthcare data, stores raw resources in PostgreSQL, transforms nested JSON using dbt, and produces analytics-ready dimensional and fact tables.

The project demonstrates a **medallion architecture (Bronze → Silver → Gold)** with automated data-quality testing, data lineage, and reproducible local infrastructure using Docker.

---

## Architecture

![FHIR Data Engineering Pipeline Architecture](docs/images/architecture.png)

```text
                    Synthea
              Synthetic FHIR R4 Data
                       │
                       ▼
             FHIR NDJSON Resources
          Patient / Encounter / Observation
                       │
                       ▼
              ┌─────────────────┐
              │ Python Ingestion│
              │  load_bronze.py │
              └────────┬────────┘
                       │
                       ▼
              ┌─────────────────┐
              │   PostgreSQL 17 │
              │  Bronze Layer   │
              │    JSONB Data   │
              └────────┬────────┘
                       │
                       │ dbt
                       ▼
              ┌─────────────────┐
              │  Silver Layer   │
              │                 │
              │ stg_patient     │
              │ stg_encounter   │
              │ stg_observation │
              └────────┬────────┘
                       │
                       │ dbt
                       ▼
              ┌─────────────────┐
              │   Gold Layer    │
              │                 │
              │ dim_patient     │
              │ fact_encounter  │
              │ fact_observation│
              │ fact_lab_results│
              │ fact_vital_signs│
              └────────┬────────┘
                       │
                       ▼
                Analytics / BI
```
![FHIR Data Engineering Lineage Graph](docs/images/Lineage Graph.png)
---

## Pipeline Layers

### Bronze — Raw FHIR Data

Python loads the source NDJSON files into PostgreSQL without modifying the underlying FHIR resources.

* FHIR resources stored as PostgreSQL `JSONB`
* Preserves the original resource structure
* Batch insertion using `psycopg2`
* Duplicate protection using `ON CONFLICT`
* Records include ingestion timestamps
* Source resources include:

  * Patient
  * Encounter
  * Observation

### Silver — Staging & Transformation

dbt transforms the raw FHIR JSON into relational staging models.

Transformations include:

* Flattening nested FHIR structures
* Extracting patient and encounter identifiers
* Parsing FHIR resource references
* Extracting observation values and units
* Extracting LOINC codes
* Handling vital-sign and laboratory observations
* Extracting relevant FHIR extensions
* Cleaning and standardizing source data

Models:

```text
stg_patient
stg_encounter
stg_observation
```

### Gold — Analytics Layer

dbt produces analytics-ready dimensional and fact models.

```text
dim_patient
fact_encounter
fact_observation
fact_lab_results
fact_vital_signs
```

The Gold layer includes transformations such as:

* Patient dimensions
* Encounter-level facts
* Observation-level facts
* Laboratory result classification
* Vital-sign pivoting
* BMI, height, weight, heart rate and blood-pressure fields
* Laboratory abnormal-result flags
* Surrogate key generation

---

## Data Quality

The project includes automated dbt data-quality tests covering:

* `NOT NULL` constraints
* Primary/business key uniqueness
* Referential integrity
* Patient relationships
* Encounter relationships
* Observation relationships

Current build result:

```text
8 table models
23 data tests

PASS = 31
WARN = 0
ERROR = 0
SKIP = 0
```

The complete dbt build executes successfully with all 31 checks passing.

---

## Data Lineage & Documentation

dbt documentation is generated from the project metadata and provides an interactive view of:

* Model dependencies
* Source-to-model relationships
* Column metadata
* Data lineage
* Model documentation
* Test coverage

The project can be explored locally using:

```bash
dbt docs generate
dbt docs serve
```

Then open:

```text
http://localhost:8080
```

---

## Tech Stack

| Technology        | Purpose                                        |
| ----------------- | ---------------------------------------------- |
| **Synthea**       | Synthetic healthcare/FHIR data generation      |
| **HL7 FHIR R4**   | Healthcare data standard                       |
| **Python**        | FHIR NDJSON ingestion                          |
| **psycopg2**      | PostgreSQL connectivity and batch loading      |
| **PostgreSQL 17** | Data warehouse and JSONB storage               |
| **dbt**           | SQL transformations, testing and documentation |
| **Docker**        | Local PostgreSQL infrastructure                |
| **SQL**           | Data transformation and modeling               |
| **Git/GitHub**    | Version control and project collaboration      |

---

## Project Structure

```text
fhir-project/
│
├── README.md
├── .gitignore
│
└── pipeline/
    │
    ├── docker-compose.yml
    ├── load_bronze.py
    │
    └── fhir_dbt/
        │
        ├── dbt_project.yml
        ├── packages.yml
        │
        ├── models/
        │   │
        │   ├── staging/
        │   │   ├── stg_patient.sql
        │   │   ├── stg_encounter.sql
        │   │   ├── stg_observation.sql
        │   │   ├── sources.yml
        │   │   └── staging_tests.yml
        │   │
        │   └── marts/
        │       ├── dim_patient.sql
        │       ├── fact_encounter.sql
        │       ├── fact_observation.sql
        │       ├── fact_lab_results.sql
        │       ├── fact_vital_signs.sql
        │       └── marts_tests.yml
        │
        └── macros/
            └── generate_schema_name.sql
```

---

## Running the Pipeline

### 1. Start PostgreSQL

From the project root:

```bash
cd ~/fhir_project

docker compose -f pipeline/docker-compose.yml up -d
```

### 2. Load the Bronze Layer

Configure the local environment variables and run:

```bash
python pipeline/load_bronze.py
```

The loader reads FHIR NDJSON resources and inserts them into PostgreSQL Bronze tables.

### 3. Run dbt

```bash
cd pipeline/fhir_dbt

dbt build
```

This builds the staging and Gold models and executes the associated data-quality tests.

### 4. Generate dbt Documentation

```bash
dbt docs generate
dbt docs serve
```

Open:

```text
http://localhost:8080
```

---

## Example Pipeline Results

The completed pipeline currently processes:

| Layer  | Model              |   Rows |
| ------ | ------------------ | -----: |
| Silver | `stg_patient`      |    109 |
| Silver | `stg_encounter`    |  5,635 |
| Silver | `stg_observation`  | 46,305 |
| Gold   | `dim_patient`      |    109 |
| Gold   | `fact_encounter`   |  5,635 |
| Gold   | `fact_observation` | 46,305 |
| Gold   | `fact_lab_results` | 29,912 |
| Gold   | `fact_vital_signs` |  2,024 |

These counts are based on the current synthetic dataset used during development.

---

## Key Engineering Concepts Demonstrated

This project demonstrates practical experience with:

* ETL/ELT pipeline development
* Healthcare data engineering
* HL7 FHIR R4 data structures
* JSON/JSONB data processing
* PostgreSQL data modeling
* Medallion architecture
* dbt staging and dimensional modeling
* Fact and dimension tables
* Surrogate keys
* Incremental/batch ingestion concepts
* Data-quality testing
* Referential integrity
* Data lineage
* Docker-based development environments
* Git/GitHub version control

---

## Project Status

**Completed**

* [x] Synthetic FHIR R4 data ingestion
* [x] PostgreSQL Bronze layer
* [x] Python NDJSON ingestion
* [x] dbt Silver staging models
* [x] dbt Gold dimensional/fact models
* [x] Automated data-quality tests
* [x] dbt documentation and lineage
* [x] Dockerized PostgreSQL environment
* [x] Git/GitHub version control
* [ ] Architecture diagram screenshot
* [ ] dbt lineage screenshot
* [ ] Portfolio documentation improvements

---

## Learning & Development

This project was developed as a hands-on learning project to understand healthcare data engineering, HL7 FHIR structures, PostgreSQL, dbt, data modeling, and modern ELT pipeline design.

AI tools and documentation were used as learning aids when working through unfamiliar FHIR concepts and implementation details. The resulting pipeline, transformations, tests, and architecture were reviewed and validated during development.

---

## Future Improvements

Potential future extensions include:

* Apache Airflow orchestration
* Cloud deployment using Azure or AWS
* Object storage for the Bronze layer
* Incremental dbt models
* CI/CD with GitHub Actions
* Additional FHIR resources such as Medication, Condition, Procedure and DiagnosticReport
* Power BI analytics layer
* Pipeline monitoring and observability
* Automated data ingestion scheduling

