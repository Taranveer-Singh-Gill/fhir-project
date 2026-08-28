WITH raw AS (
    SELECT
        id,
        resource,
        loaded_at
    FROM {{ source('bronze', 'raw_encounter') }}
)

SELECT
    id AS encounter_id,

    -- Patient reference: extract UUID from "Patient/uuid"
    REPLACE(
    REPLACE(resource->'subject'->>'reference', 'Patient/', ''),
    'urn:uuid:',
    ''
) AS patient_id,

    -- Encounter details
    resource->>'status' AS status,
    resource->'class'->>'code' AS class_code,
    resource->'type'->0->'coding'->0->>'code' AS type_code,
    resource->'type'->0->'coding'->0->>'display' AS type_display,

    -- Period
    (resource->'period'->>'start')::TIMESTAMPTZ AS period_start,
    (resource->'period'->>'end')::TIMESTAMPTZ AS period_end,

    -- Practitioner
    resource->'participant'->0->'individual'->>'display' AS practitioner_display,

    -- Location
    resource->'location'->0->'location'->>'display' AS location_display,

    -- Service provider
    resource->'serviceProvider'->>'display' AS service_provider,

    loaded_at

FROM raw
