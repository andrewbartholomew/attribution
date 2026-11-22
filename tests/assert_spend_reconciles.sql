-- Spend in roi_by_channel (one scheme) must equal spend in the contract table.
with roi as (
    select sum(spend) as spend from {{ ref('roi_by_channel') }} where scheme = '{{ var("attribution_schemes")[0] }}'
),
src as (
    select sum(spend) as spend from {{ ref('ad_spend') }}
)
select roi.spend as roi_spend, src.spend as source_spend
from roi, src
where abs(coalesce(roi.spend, 0) - coalesce(src.spend, 0)) > 0.01
