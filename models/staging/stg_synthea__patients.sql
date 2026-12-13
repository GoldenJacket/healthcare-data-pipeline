-- PII (SSN, license, passport, names, street address, lat/lon) is dropped here and never reaches the warehouse.
select
    id::varchar            as patient_id,
    birthdate::date        as birth_date,
    deathdate::date        as death_date,
    gender,
    race,
    ethnicity,
    marital                as marital_status,
    county,
    state,
    lpad(zip::varchar, 5, '0') as zip,
    income::integer        as income
from {{ source('synthea', 'patients') }}
