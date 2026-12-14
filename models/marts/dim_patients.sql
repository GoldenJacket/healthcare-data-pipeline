with enc as (
    select
        patient_id,
        count(*)                  as encounter_count,
        sum(total_claim_cost)     as lifetime_claim_cost,
        max(started_at)::date     as last_encounter_date
    from {{ ref('fct_encounters') }}
    group by 1
),

cond as (
    select patient_id, count(distinct condition_code) as distinct_condition_count
    from {{ ref('stg_synthea__conditions') }}
    group by 1
)

select
    p.patient_id,
    p.birth_date,
    p.death_date,
    p.death_date is not null as is_deceased,
    {{ dbt.datediff('p.birth_date', 'coalesce(p.death_date, current_date)', 'year') }} as age_years,
    p.gender,
    p.race,
    p.ethnicity,
    p.county,
    p.income,
    coalesce(enc.encounter_count, 0)          as encounter_count,
    coalesce(enc.lifetime_claim_cost, 0)      as lifetime_claim_cost,
    enc.last_encounter_date,
    coalesce(cond.distinct_condition_count, 0) as distinct_condition_count
from {{ ref('stg_synthea__patients') }} p
left join enc using (patient_id)
left join cond using (patient_id)
