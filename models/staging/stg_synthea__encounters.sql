select
    id::varchar                    as encounter_id,
    patient::varchar               as patient_id,
    organization::varchar          as organization_id,
    payer::varchar                 as payer_id,
    encounterclass                 as encounter_class,
    code::varchar                  as encounter_code,
    description                    as encounter_description,
    start::timestamp               as started_at,
    stop::timestamp                as stopped_at,
    base_encounter_cost::decimal(12, 2) as base_cost,
    total_claim_cost::decimal(12, 2)    as total_claim_cost,
    payer_coverage::decimal(12, 2)      as payer_coverage,
    reasoncode::varchar            as reason_code,
    reasondescription              as reason_description
from {{ source('synthea', 'encounters') }}
