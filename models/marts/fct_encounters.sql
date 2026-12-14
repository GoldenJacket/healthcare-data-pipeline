select
    e.encounter_id,
    e.patient_id,
    e.encounter_class,
    e.encounter_description,
    e.reason_description,
    e.started_at,
    e.stopped_at,
    {{ dbt.datediff('e.started_at', 'e.stopped_at', 'minute') }} as duration_minutes,
    o.organization_name,
    p.payer_name,
    e.total_claim_cost,
    e.payer_coverage,
    e.total_claim_cost - e.payer_coverage as patient_cost
from {{ ref('stg_synthea__encounters') }} e
left join {{ ref('stg_synthea__payers') }} p using (payer_id)
left join {{ ref('stg_synthea__organizations') }} o using (organization_id)
