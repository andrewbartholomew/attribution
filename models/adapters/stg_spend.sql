{#- ADAPTER (edit per client): daily ad spend. Required: spend_date, platform, campaign, spend.
    platform is mapped to channel/subchannel via the spend_channel_map seed so spend lines up
    with the touchpoint taxonomy. campaign should match utm_campaign when possible. -#}
select
    s.spend_date,
    m.channel,
    m.subchannel,
    lower(s.campaign) as campaign,
    s.spend,
    s.impressions,
    s.clicks
from {{ raw('spend') }} s
left join {{ ref('spend_channel_map') }} m using (platform)
