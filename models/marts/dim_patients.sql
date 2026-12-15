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
),

pat as (
    select *, coalesce(death_date, current_date) as age_as_of
    from {{ ref('stg_synthea__patients') }}
)

select
    p.patient_id,
    p.birth_date,
    p.death_date,
    p.death_date is not null as is_deceased,
    -- full years: subtract one if the birthday has not come round yet in the as-of year
    year(p.age_as_of) - year(p.birth_date)
        - case when month(p.age_as_of) * 100 + day(p.age_as_of) < month(p.birth_date) * 100 + day(p.birth_date) then 1 else 0 end
        as age_years,
    p.gender,
    p.race,
    p.ethnicity,
    p.county,
    p.income,
    coalesce(enc.encounter_count, 0)          as encounter_count,
    coalesce(enc.lifetime_claim_cost, 0)      as lifetime_claim_cost,
    enc.last_encounter_date,
    coalesce(cond.distinct_condition_count, 0) as distinct_condition_count
from pat p
left join enc using (patient_id)
left join cond using (patient_id)
