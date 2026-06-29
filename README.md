# HL7 FHIR End-to-End Data Engineering Pipeline

## Overview
A production-style ELT pipeline that ingests synthetic HL7 FHIR R4 healthcare data and transforms it into an analytics-ready data warehouse using the medallion architecture (bronze → silver → gold).

## Architecture
- **Source Data:** Synthea-generated FHIR R4 NDJSON (Patient, Encounter, Observation resources)
- **Bronze Layer:** Python loads raw FHIR JSON into PostgreSQL JSONB tables — zero transformation
- **Silver Layer:** dbt flattens nested FHIR structures, parses resource references into foreign keys, extracts extensions (race, ethnicity, geolocation), and cleans synthetic artifacts
- **Gold Layer:** dbt builds dimension and fact tables (dim_patient, fact_vital_signs, fact_lab_results) with calculated fields, lab panel classification, and abnormal result flagging

## Tech Stack
- **Synthea** — synthetic FHIR R4 patient generator ([synthea.mitre.org](https://synthea.mitre.org/))
- **Python** — NDJSON ingestion with psycopg2 batch loading
- **PostgreSQL 17** — running in Docker with JSONB for native JSON querying
- **dbt** — SQL-based transformations with automated testing (23 data tests) and documentation
- **Docker** — containerized database with persistent volume mounts

## Pipeline Status
- [x] Pipeline 1: PostgreSQL + Python + dbt (complete)

## Development Approach
Built collaboratively using Claude AI for bridging knowledge gaps in HL7 FHIR data standards, alongside other learning resources. All code and architecture decisions are documented and understood end-to-end.
