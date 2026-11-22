{#- CONTRACT: touchpoints. Unions every touchpoint adapter, then classifies channel/subchannel
    with the rules in seeds/channel_rules.csv (lowest priority number wins).
    Rules match a lower-cased field value with a regex. Fields available:
      source_medium  -> 'utm_source|utm_medium'   (null when both are empty)
      utm_campaign
      referrer_host
    No match: no utm and no referrer -> direct; anything else -> unclassified. -#}
{% set adapters = [ref('int_touchpoints_sessions')] %}

with unioned as (

    {{ dbt_utils.union_relations(relations=adapters) }}

),

fields as (

    select touchpoint_id, 'source_medium' as field,
        nullif(concat(coalesce(utm_source, ''), '|', coalesce(utm_medium, '')), '|') as value
    from unioned
    union all
    select touchpoint_id, 'utm_campaign', utm_campaign from unioned
    union all
    select touchpoint_id, 'referrer_host', referrer_host from unioned

),

matched as (

    select
        f.touchpoint_id,
        r.rule_id,
        r.channel,
        r.subchannel
    from fields f
    inner join {{ ref('channel_rules') }} r
        on f.field = r.match_field
        and regexp_contains(f.value, r.pattern)
    where f.value is not null
    qualify row_number() over (partition by f.touchpoint_id order by r.priority, r.rule_id) = 1

)

select
    u.touchpoint_id,
    u.customer_id,
    u.anonymous_id,
    u.touchpoint_type,
    u.touchpoint_at,
    coalesce(
        m.channel,
        case
            when u.utm_source is null and u.utm_medium is null and u.referrer_host is null then 'direct'
            else 'unclassified'
        end
    ) as channel,
    coalesce(
        m.subchannel,
        if(m.channel = 'referral', u.referrer_domain, null),
        if(m.channel in ('organic_search', 'organic_social', 'community', 'review_sites'), u.referrer_domain, null),
        'none'
    ) as subchannel,
    m.rule_id as classification_rule_id,
    u.utm_source,
    u.utm_medium,
    u.utm_campaign,
    u.utm_content,
    u.utm_term,
    u.referrer_host,
    u.landing_url
from unioned u
left join matched m using (touchpoint_id)
