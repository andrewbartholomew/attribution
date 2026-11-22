{#- Credit per conversion x touchpoint x scheme (long format).
    Eligible touchpoints: same customer, within attribution_window_days before the conversion
    (plus a small grace). Conversions with no eligible touchpoint get one row with
    channel = 'unattributed'. Weights for each (conversion, scheme) sum to 1.
    Add a scheme: edit macros/credit_weight.sql and the attribution_schemes var. -#}
with candidates as (

    select
        c.conversion_id,
        c.customer_id,
        c.conversion_type,
        c.converted_at,
        c.converted_date,
        c.value,
        t.touchpoint_id,
        t.touchpoint_at,
        t.channel,
        t.subchannel,
        t.utm_campaign as campaign
    from {{ ref('conversions') }} c
    left join {{ ref('touchpoints') }} t
        on t.customer_id = c.customer_id
        and t.touchpoint_at <= timestamp_add(c.converted_at, interval {{ var('conversion_grace_minutes') }} minute)
        and t.touchpoint_at >= timestamp_sub(c.converted_at, interval {{ var('attribution_window_days') }} day)

),

ordered as (

    select
        *,
        if(touchpoint_id is not null,
           row_number() over (partition by conversion_id order by touchpoint_at, touchpoint_id),
           null) as initial_order
    from candidates

),

{% if var('drop_nonfirst_direct') %}
-- a direct visit only counts as the first touch: it signals something unseen upstream,
-- but in the middle of a journey it is assumed to be caused by an earlier touch
kept as (

    select * from ordered
    where touchpoint_id is null or channel != 'direct' or initial_order = 1

),
{% else %}
kept as (

    select * from ordered

),
{% endif %}

numbered as (

    select
        *,
        if(touchpoint_id is not null,
           row_number() over (partition by conversion_id order by touchpoint_at, touchpoint_id),
           null) as touch_order,
        count(touchpoint_id) over (partition by conversion_id) as touch_count
    from kept

),

weighted as (

    select
        n.*,
        scheme,
        {{ credit_weight('scheme', 'touch_order', 'touch_count') }} as weight
    from numbered n
    cross join unnest({{ schemes_array() }}) as scheme

)

select
    conversion_id,
    customer_id,
    conversion_type,
    converted_at,
    converted_date,
    scheme,
    touchpoint_id,
    touchpoint_at,
    touch_order,
    touch_count,
    coalesce(channel, 'unattributed') as channel,
    coalesce(subchannel, 'none') as subchannel,
    campaign,
    weight,
    cast(weight * value as numeric) as credited_value
from weighted
where weight > 0
