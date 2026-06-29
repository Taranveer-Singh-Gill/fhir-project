WITH raw AS (
    SELECT
        id,
        resource,
        loaded_at
    FROM {{ source('bronze', 'raw_patient') }}
)

SELECT
    id AS patient_id,

    -- Name
    REGEXP_REPLACE(resource->'name'->0->>'family', '[0-9]+$', '') AS last_name,
    REGEXP_REPLACE(resource->'name'->0->'given'->>0, '[0-9]+$', '') AS first_name,
    resource->'name'->0->'prefix'->>0 AS prefix,

    -- Demographics
    resource->>'gender' AS gender,
    (resource->>'birthDate')::DATE AS birth_date,
    resource->'maritalStatus'->'coding'->0->>'display' AS marital_status,
    resource->'communication'->0->'language'->'coding'->0->>'display' AS language,

    -- Birth sex (from extensions)
    (
        SELECT ext->>'valueCode'
        FROM jsonb_array_elements(resource->'extension') AS ext
        WHERE ext->>'url' = 'http://hl7.org/fhir/us/core/StructureDefinition/us-core-birthsex'
    ) AS birth_sex,

    -- Race (from extensions)
    (
        SELECT sub_ext->'valueCoding'->>'display'
        FROM jsonb_array_elements(resource->'extension') AS ext,
             jsonb_array_elements(ext->'extension') AS sub_ext
        WHERE ext->>'url' = 'http://hl7.org/fhir/us/core/StructureDefinition/us-core-race'
          AND sub_ext->>'url' = 'ombCategory'
    ) AS race,

    -- Ethnicity (from extensions)
    (
        SELECT sub_ext->'valueCoding'->>'display'
        FROM jsonb_array_elements(resource->'extension') AS ext,
             jsonb_array_elements(ext->'extension') AS sub_ext
        WHERE ext->>'url' = 'http://hl7.org/fhir/us/core/StructureDefinition/us-core-ethnicity'
          AND sub_ext->>'url' = 'ombCategory'
    ) AS ethnicity,

    -- Identifiers
    (
        SELECT ident->>'value'
        FROM jsonb_array_elements(resource->'identifier') AS ident
        WHERE ident->'type'->'coding'->0->>'code' = 'MR'
    ) AS mrn,

    (
        SELECT ident->>'value'
        FROM jsonb_array_elements(resource->'identifier') AS ident
        WHERE ident->'type'->'coding'->0->>'code' = 'SS'
    ) AS ssn,

    -- Contact
    resource->'telecom'->0->>'value' AS phone,

    -- Address
    resource->'address'->0->'line'->>0 AS address_line,
    resource->'address'->0->>'city' AS city,
    resource->'address'->0->>'state' AS state,
    resource->'address'->0->>'postalCode' AS postal_code,
    resource->'address'->0->>'country' AS country,

    -- Geolocation (nested in address extension)
    (
        SELECT (geo_ext->>'valueDecimal')::NUMERIC
        FROM jsonb_array_elements(resource->'address'->0->'extension') AS addr_ext,
             jsonb_array_elements(addr_ext->'extension') AS geo_ext
        WHERE addr_ext->>'url' = 'http://hl7.org/fhir/StructureDefinition/geolocation'
          AND geo_ext->>'url' = 'latitude'
    ) AS latitude,

    (
        SELECT (geo_ext->>'valueDecimal')::NUMERIC
        FROM jsonb_array_elements(resource->'address'->0->'extension') AS addr_ext,
             jsonb_array_elements(addr_ext->'extension') AS geo_ext
        WHERE addr_ext->>'url' = 'http://hl7.org/fhir/StructureDefinition/geolocation'
          AND geo_ext->>'url' = 'longitude'
    ) AS longitude,

    loaded_at

FROM raw