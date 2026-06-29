WITH vitals AS (
    SELECT
        observation_id,
        patient_id,
        encounter_id,
        effective_datetime,
        loinc_code,
        display_name,
        value_numeric,
        value_unit,
        systolic,
        diastolic
    FROM {{ ref('stg_observation') }}
    WHERE category = 'vital-signs'
),

pivoted AS (
    SELECT
        encounter_id,
        patient_id,
        MIN(effective_datetime) AS vital_datetime,

        MAX(CASE WHEN loinc_code = '8302-2' THEN value_numeric END) AS height_cm,
        MAX(CASE WHEN loinc_code = '29463-7' THEN value_numeric END) AS weight_kg,
        MAX(CASE WHEN loinc_code = '39156-5' THEN value_numeric END) AS bmi,
        MAX(CASE WHEN loinc_code = '8867-4' THEN value_numeric END) AS heart_rate,
        MAX(CASE WHEN loinc_code = '9279-1' THEN value_numeric END) AS respiratory_rate,
        MAX(CASE WHEN loinc_code = '85354-9' THEN systolic END) AS systolic_bp,
        MAX(CASE WHEN loinc_code = '85354-9' THEN diastolic END) AS diastolic_bp,
        MAX(CASE WHEN loinc_code = '72514-3' THEN value_numeric END) AS pain_severity

    FROM vitals
    GROUP BY encounter_id, patient_id
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['encounter_id', 'patient_id']) }} AS vital_sign_id,
    encounter_id,
    patient_id,
    vital_datetime,
    height_cm,
    weight_kg,
    bmi,
    heart_rate,
    respiratory_rate,
    systolic_bp,
    diastolic_bp,
    pain_severity
FROM pivoted