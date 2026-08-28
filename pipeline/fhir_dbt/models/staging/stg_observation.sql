WITH raw AS (
    SELECT
        id,
        resource,
        loaded_at
    FROM {{ source('bronze', 'raw_observation') }}
)

SELECT
    id AS observation_id,

    -- References: extract UUIDs
REPLACE(
    REPLACE(resource->'subject'->>'reference', 'Patient/', ''),
    'urn:uuid:',
    ''
) AS patient_id,

REPLACE(
    REPLACE(resource->'encounter'->>'reference', 'Encounter/', ''),
    'urn:uuid:',
    ''
) AS encounter_id,	

    -- Observation metadata
    resource->>'status' AS status,
    resource->'category'->0->'coding'->0->>'code' AS category,
    resource->'category'->0->'coding'->0->>'display' AS category_display,

    -- What was measured (LOINC code)
    resource->'code'->'coding'->0->>'system' AS code_system,
    resource->'code'->'coding'->0->>'code' AS loinc_code,
    resource->'code'->'coding'->0->>'display' AS display_name,

    -- When
    (resource->>'effectiveDateTime')::TIMESTAMPTZ AS effective_datetime,

    -- Value: quantity (numeric measurements)
    (resource->'valueQuantity'->>'value')::NUMERIC AS value_numeric,
    resource->'valueQuantity'->>'unit' AS value_unit,

    -- Value: codeable concept (coded values like smoking status)
    resource->'valueCodeableConcept'->'coding'->0->>'display' AS value_text,

    -- Component values (blood pressure, surveys)
    -- Systolic
    (
        SELECT (comp->'valueQuantity'->>'value')::NUMERIC
        FROM jsonb_array_elements(resource->'component') AS comp
        WHERE comp->'code'->'coding'->0->>'code' = '8480-6'
    ) AS systolic,

    -- Diastolic
    (
        SELECT (comp->'valueQuantity'->>'value')::NUMERIC
        FROM jsonb_array_elements(resource->'component') AS comp
        WHERE comp->'code'->'coding'->0->>'code' = '8462-4'
    ) AS diastolic,

    loaded_at

FROM raw
