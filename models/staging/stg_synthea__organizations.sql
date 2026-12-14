select
    id::string as organization_id,
    name        as organization_name,
    city,
    state
from {{ source('synthea', 'organizations') }}
