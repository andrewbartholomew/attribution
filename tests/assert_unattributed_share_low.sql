{{ config(severity='warn') }}
-- Share of first_payment conversions with no touchpoint in the window. High usually means
-- an identity gap (anonymous sessions never linked to a customer) or a missing touch source.
select
    safe_divide(countif(channel = 'unattributed'), count(*)) as unattributed_share
from {{ ref('attribution_credit') }}
where conversion_type = 'first_payment' and scheme = '{{ var("attribution_schemes")[0] }}'
having safe_divide(countif(channel = 'unattributed'), count(*)) > {{ var('max_unattributed_share') }}
