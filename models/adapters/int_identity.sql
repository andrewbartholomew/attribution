{#- anonymous_id -> customer_id. A customer is identified once any event on the device
    carries a user_id, which back-fills their earlier anonymous sessions on that device.
    Deliberately simple; swap in a real identity graph if a client has one. -#}
select
    anonymous_id,
    array_agg(user_id order by event_at, event_id limit 1)[offset(0)] as customer_id
from {{ ref('stg_events') }}
where user_id is not null and anonymous_id is not null
group by 1
