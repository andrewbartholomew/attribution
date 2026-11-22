{{ config(severity='warn') }}
-- Share of touchpoints no rule could classify. High = missing rules in seeds/channel_rules.csv
-- or untracked utm values; the top offenders are listed to make the fix obvious.
with total as (select count(*) as n from {{ ref('touchpoints') }}),
bad as (
    select utm_source, utm_medium, referrer_host, count(*) as touchpoints
    from {{ ref('touchpoints') }}
    where channel = 'unclassified'
    group by 1, 2, 3
)
select b.*, safe_divide(sum(b.touchpoints) over (), t.n) as unclassified_share
from bad b, total t
where safe_divide((select sum(touchpoints) from bad), t.n) > {{ var('max_unclassified_share') }}
order by touchpoints desc
