{#- CONTRACT: conversions. Credit is assigned per conversion.
      signup         value 0
      first_payment  value = payment revenue within ltv_window_days of the first payment -#}
with signups as (

    select
        customer_id,
        'signup' as conversion_type,
        signup_at as converted_at,
        0.0 as value
    from {{ ref('customers') }}

),

first_payments as (

    select
        c.customer_id,
        'first_payment' as conversion_type,
        c.first_payment_at as converted_at,
        sum(p.amount) as value
    from {{ ref('customers') }} c
    inner join {{ ref('stg_payments') }} p
        on p.customer_id = c.customer_id
        and p.paid_at < timestamp_add(c.first_payment_at, interval {{ var('ltv_window_days') }} day)
    where c.first_payment_at is not null
    group by 1, 2, 3

),

unioned as (

    select * from signups
    union all
    select * from first_payments

)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'conversion_type']) }} as conversion_id,
    customer_id,
    conversion_type,
    converted_at,
    cast(converted_at as date) as converted_date,
    cast(value as numeric) as value
from unioned
