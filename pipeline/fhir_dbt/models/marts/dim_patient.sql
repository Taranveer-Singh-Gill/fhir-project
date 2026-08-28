{{ config(
    materialized='table',
    schema='gold'
) }}

SELECT
    patient_id,
    first_name,
    last_name,
    prefix,
    gender,
    birth_date,
    marital_status,
    language,
    birth_sex,
    race,
    ethnicity,
    mrn,
    phone,
    address_line,
    city,
    state,
    postal_code,
    country,
    latitude,
    longitude,
    loaded_at

FROM {{ ref('stg_patient') }}
