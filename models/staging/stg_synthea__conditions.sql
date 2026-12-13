select
    patient::varchar   as patient_id,
    encounter::varchar as encounter_id,
    code::varchar      as condition_code,
    description        as condition_description,
    start::date        as onset_date,
    stop::date         as resolved_date
from {{ source('synthea', 'conditions') }}
