{#- ADAPTER (edit per client): page-view or session events -> standard columns.
    Required output: event_id, anonymous_id, user_id (null until identified), event_at,
    page_url, referrer_url, is_bot. Add bot / internal-traffic filters here. -#}
select
    event_id,
    anonymous_id,
    user_id,
    event_at,
    page_url,
    nullif(referrer_url, '') as referrer_url,
    false as is_bot
from {{ raw('events') }}
