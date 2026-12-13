select
    id::varchar as payer_id,
    name        as payer_name,
    ownership   as payer_ownership
from {{ source('synthea', 'payers') }}
