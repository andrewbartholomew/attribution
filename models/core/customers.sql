{#- CONTRACT: customers. -#}
select
    u.customer_id,
    u.signup_at,
    min(p.paid_at) as first_payment_at
from {{ ref('stg_users') }} u
left join {{ ref('stg_payments') }} p using (customer_id)
group by 1, 2
