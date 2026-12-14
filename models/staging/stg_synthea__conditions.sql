select
    patient::string   as patient_id,
    encounter::string as encounter_id,
    code::string      as condition_code,
    description        as condition_description,
    start::date        as onset_date,
    stop::date         as resolved_date
from {{ source('synthea', 'conditions') }}
