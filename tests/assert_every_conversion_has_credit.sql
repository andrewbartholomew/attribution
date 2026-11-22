select c.conversion_id
from {{ ref('conversions') }} c
left join (select distinct conversion_id from {{ ref('attribution_credit') }}) a using (conversion_id)
where a.conversion_id is null
