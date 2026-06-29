WITH patients AS (
    SELECT * FROM {{ ref('stg_patient') }}
),

encounter_stats AS (
    SELECT
        patient_id,
        COUNT(*) AS total_encounters,
        MIN(period_start) AS first_encounter,
        MAX(period_start) AS last_encounter
    FROM {{ ref('stg_encounter') }}
    GROUP BY patient_id
)

SELECT
    p.patient_id,
    p.mrn,
    p.first_name,
    p.last_name,
    p.prefix,
    p.gender,
    p.birth_sex,
    p.birth_date,
    DATE_PART('year', AGE(p.birth_date))::INT AS age,
    p.race,
    p.ethnicity,
    p.marital_status,
    p.language,
    p.phone,
    p.address_line,
    p.city,
    p.state,
    p.postal_code,
    p.country,
    p.latitude,
    p.longitude,
    e.total_encounters,
    e.first_encounter,
    e.last_encounter
FROM patients p
LEFT JOIN encounter_stats e ON p.patient_id = e.patient_id
