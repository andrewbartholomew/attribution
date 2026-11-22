{#- ADAPTER: sessions -> touchpoints contract (see models/core/_contracts.yml).
    One adapter per touchpoint source (surveys, coupons, ...); list each in core/touchpoints.sql. -#}
select
    s.session_id as touchpoint_id,
    i.customer_id,
    s.anonymous_id,
    'session' as touchpoint_type,
    s.session_started_at as touchpoint_at,
    s.utm_source,
    s.utm_medium,
    s.utm_campaign,
    s.utm_content,
    s.utm_term,
    s.referrer_host,
    {{ registered_domain('s.referrer_host') }} as referrer_domain,
    s.landing_url
from {{ ref('int_sessions') }} s
left join {{ ref('int_identity') }} i using (anonymous_id)
