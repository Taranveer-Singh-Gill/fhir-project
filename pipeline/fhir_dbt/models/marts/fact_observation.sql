{{ config(
    materialized='table',
    schema='gold'
) }}

SELECT
    observation_id,
    patient_id,
    encounter_id,

    status,
    category,
    category_display,

    code_system,
    loinc_code,
    display_name,

    effective_datetime,

    value_numeric,
    value_unit,
    value_text,

    systolic,
    diastolic,

    loaded_at

FROM {{ ref('stg_observation') }}
