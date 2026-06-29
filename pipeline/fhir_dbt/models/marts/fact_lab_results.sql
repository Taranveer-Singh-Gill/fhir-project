WITH labs AS (
    SELECT
        observation_id,
        patient_id,
        encounter_id,
        effective_datetime,
        loinc_code,
        display_name,
        value_numeric,
        value_unit,
        value_text
    FROM {{ ref('stg_observation') }}
    WHERE category = 'laboratory'
      AND (value_numeric IS NOT NULL OR value_text IS NOT NULL)
)

SELECT
    observation_id AS lab_result_id,
    patient_id,
    encounter_id,
    effective_datetime,
    loinc_code,
    display_name,

    -- Classify into lab panels
    CASE
        WHEN loinc_code IN ('2339-0','38483-4','49765-1','2947-0','6298-4','2069-3','20565-8','6299-2')
            THEN 'Basic Metabolic Panel'
        WHEN loinc_code IN ('2345-7','3094-0','2160-0','17861-6','2951-2','2823-3','2075-0','2028-9')
            THEN 'Comprehensive Metabolic Panel'
        WHEN loinc_code IN ('2885-2','1751-7','1975-2','6768-6','1742-6','1920-8','10834-0')
            THEN 'Hepatic Panel'
        WHEN loinc_code IN ('2093-3','2571-8','18262-6','2085-9')
            THEN 'Lipid Panel'
        WHEN loinc_code IN ('718-7','6690-2','789-8','787-2','785-6','786-4','788-0','777-3','4544-3',
                            '32207-3','32623-1','770-8','736-9','5905-5','713-8','706-2',
                            '751-8','731-0','742-7','711-2','704-7')
            THEN 'Complete Blood Count'
        WHEN loinc_code = '4548-4'
            THEN 'Hemoglobin A1c'
        WHEN loinc_code = '33914-3'
            THEN 'Glomerular Filtration Rate'
        WHEN loinc_code IN ('5811-5','5803-2','5792-7','2514-8','5804-0','5802-4','5794-3',
                            '5799-2','5767-9','32167-9','5778-6','25428-4','20505-4','5770-3',
                            '5797-6','20454-5','34533-0')
            THEN 'Urinalysis'
        WHEN loinc_code IN ('2744-1','2019-8','2703-7','1960-4','2746-6','2021-4','2705-2','14627-4','2027-1')
            THEN 'Blood Gas'
        WHEN loinc_code IN ('6301-6','5902-2','3173-2','3184-9')
            THEN 'Coagulation'
        WHEN loinc_code IN ('2276-4','2498-4','2500-7','2502-3')
            THEN 'Iron Studies'
        ELSE 'Other'
    END AS lab_panel,

    value_numeric,
    value_unit,
    value_text,

    -- Reference ranges (common clinical ranges for key labs)
    CASE
        WHEN loinc_code IN ('2339-0','2345-7') THEN 70.0
        WHEN loinc_code IN ('38483-4','2160-0') THEN 0.7
        WHEN loinc_code IN ('2947-0','2951-2') THEN 136.0
        WHEN loinc_code IN ('6298-4','2823-3') THEN 3.5
        WHEN loinc_code = '4548-4' THEN 4.0
        WHEN loinc_code = '2093-3' THEN 0.0
        WHEN loinc_code = '718-7' THEN 12.0
        WHEN loinc_code = '777-3' THEN 150.0
        WHEN loinc_code = '33914-3' THEN 60.0
    END AS reference_low,

    CASE
        WHEN loinc_code IN ('2339-0','2345-7') THEN 100.0
        WHEN loinc_code IN ('38483-4','2160-0') THEN 1.3
        WHEN loinc_code IN ('2947-0','2951-2') THEN 145.0
        WHEN loinc_code IN ('6298-4','2823-3') THEN 5.0
        WHEN loinc_code = '4548-4' THEN 5.6
        WHEN loinc_code = '2093-3' THEN 200.0
        WHEN loinc_code = '718-7' THEN 17.5
        WHEN loinc_code = '777-3' THEN 400.0
        WHEN loinc_code = '33914-3' THEN 120.0
    END AS reference_high,

    -- Flag abnormal results
    CASE
        WHEN value_numeric IS NULL THEN NULL
        WHEN loinc_code IN ('2339-0','2345-7') AND value_numeric NOT BETWEEN 70.0 AND 100.0 THEN 'ABNORMAL'
        WHEN loinc_code IN ('38483-4','2160-0') AND value_numeric NOT BETWEEN 0.7 AND 1.3 THEN 'ABNORMAL'
        WHEN loinc_code IN ('2947-0','2951-2') AND value_numeric NOT BETWEEN 136.0 AND 145.0 THEN 'ABNORMAL'
        WHEN loinc_code IN ('6298-4','2823-3') AND value_numeric NOT BETWEEN 3.5 AND 5.0 THEN 'ABNORMAL'
        WHEN loinc_code = '4548-4' AND value_numeric NOT BETWEEN 4.0 AND 5.6 THEN 'ABNORMAL'
        WHEN loinc_code = '2093-3' AND value_numeric > 200.0 THEN 'ABNORMAL'
        WHEN loinc_code = '718-7' AND value_numeric NOT BETWEEN 12.0 AND 17.5 THEN 'ABNORMAL'
        WHEN loinc_code = '777-3' AND value_numeric NOT BETWEEN 150.0 AND 400.0 THEN 'ABNORMAL'
        WHEN loinc_code = '33914-3' AND value_numeric < 60.0 THEN 'ABNORMAL'
        ELSE 'NORMAL'
    END AS abnormal_flag

FROM labs
