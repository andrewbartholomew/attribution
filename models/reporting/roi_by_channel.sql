{#- Daily credit and spend by scheme x channel x subchannel, with efficiency metrics.
    Spend is repeated for every scheme: ALWAYS filter to one scheme before summing spend.
    Credit is dated by conversion date; spend by spend date (see docs/ for lag caveats). -#}
with credit as (

    select
        converted_date as date,
        scheme,
        channel,
        subchannel,
        sum(if(conversion_type = 'signup', weight, 0)) as credited_signups,
        sum(if(conversion_type = 'first_payment', weight, 0)) as credited_paying_customers,
        sum(credited_value) as credited_revenue
    from {{ ref('attribution_credit') }}
    group by 1, 2, 3, 4

),

spend as (

    select
        s.spend_date as date,
        scheme,
        s.channel,
        s.subchannel,
        sum(s.spend) as spend,
        sum(s.impressions) as impressions,
        sum(s.clicks) as clicks
    from {{ ref('ad_spend') }} s
    cross join unnest({{ schemes_array() }}) as scheme
    group by 1, 2, 3, 4

),

joined as (

    select
        coalesce(c.date, s.date) as date,
        coalesce(c.scheme, s.scheme) as scheme,
        coalesce(c.channel, s.channel) as channel,
        coalesce(c.subchannel, s.subchannel) as subchannel,
        coalesce(c.credited_signups, 0) as credited_signups,
        coalesce(c.credited_paying_customers, 0) as credited_paying_customers,
        coalesce(c.credited_revenue, 0) as credited_revenue,
        coalesce(s.spend, 0) as spend,
        s.impressions,
        s.clicks
    from credit c
    full outer join spend s
        on c.date = s.date and c.scheme = s.scheme
        and c.channel = s.channel and c.subchannel = s.subchannel

)

select
    *,
    safe_divide(credited_revenue, spend) as roas,
    safe_divide(spend, credited_signups) as cost_per_signup,
    safe_divide(spend, credited_paying_customers) as cost_per_paying_customer
from joined
