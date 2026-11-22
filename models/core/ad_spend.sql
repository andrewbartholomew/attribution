{#- CONTRACT: ad_spend. Daily spend by channel/subchannel/campaign. -#}
select
    spend_date,
    coalesce(channel, 'unmapped') as channel,
    coalesce(subchannel, 'none') as subchannel,
    campaign,
    spend,
    impressions,
    clicks
from {{ ref('stg_spend') }}
