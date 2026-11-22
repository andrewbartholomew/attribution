{#- ADAPTER (edit per client): one row per user. Required: customer_id, signup_at. -#}
select
    user_id as customer_id,
    signup_at
from {{ raw('users') }}
