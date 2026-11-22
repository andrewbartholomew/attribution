{#- ADAPTER (edit per client): successful payment-processing revenue.
    Required: payment_id, customer_id, paid_at, amount (revenue to the client, not volume). -#}
select
    payment_id,
    user_id as customer_id,
    paid_at,
    amount
from {{ raw('payments') }}
where status = 'succeeded'
