-- Every conversion x scheme must hand out exactly 1 unit of credit.
select conversion_id, scheme, sum(weight) as total_weight
from {{ ref('attribution_credit') }}
group by 1, 2
having abs(sum(weight) - 1) > 0.000001
