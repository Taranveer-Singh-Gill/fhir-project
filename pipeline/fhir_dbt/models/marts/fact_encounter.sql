{{ config(
    materialized='table',
    schema='gold'
) }}

SELECT
    encounter_id,
    patient_id,

    status,
    class_code,
    type_code,
    type_display,

    period_start,
    period_end,

    EXTRACT(
        EPOCH FROM (period_end - period_start)
    ) / 60 AS duration_minutes,

    practitioner_display,
    location_display,
    service_provider,

    loaded_at

FROM {{ ref('stg_encounter') }}
