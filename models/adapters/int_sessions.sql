{#- Sessionize raw events with the standard timeout model (default 30 min of inactivity).
    A session's attribution comes from its landing event: utm params, click ids, referrer. -#}
with events as (

    select * from {{ ref('stg_events') }}
    where not is_bot and anonymous_id is not null

),

flagged as (

    select
        *,
        coalesce(
            timestamp_diff(
                event_at,
                lag(event_at) over (partition by anonymous_id order by event_at, event_id),
                second
            ) >= {{ var('session_timeout_minutes') }} * 60,
            true
        ) as is_session_start
    from events

),

numbered as (

    select
        *,
        countif(is_session_start) over (
            partition by anonymous_id
            order by event_at, event_id
            rows between unbounded preceding and current row
        ) as session_number
    from flagged

),

sessions as (

    select
        anonymous_id,
        session_number,
        -- landing event: earliest, preferring one that carries utm params
        array_agg(
            struct(event_id, page_url, referrer_url)
            order by event_at, if(page_url like '%utm_%', 0, 1), event_id
            limit 1
        )[offset(0)] as landing,
        min(event_at) as session_started_at,
        max(event_at) as session_ended_at,
        count(*) as event_count
    from numbered
    group by 1, 2

),

parsed as (

    select
        *,
        {{ url_host('landing.referrer_url') }} as raw_referrer_host,
        {{ utm_param('landing.page_url', 'source') }} as p_source,
        {{ utm_param('landing.page_url', 'medium') }} as p_medium,
        {{ utm_param('landing.page_url', 'campaign') }} as utm_campaign,
        {{ utm_param('landing.page_url', 'content') }} as utm_content,
        {{ utm_param('landing.page_url', 'term') }} as utm_term,
        {{ has_url_param('landing.page_url', 'gclid') }} as has_gclid,
        {{ has_url_param('landing.page_url', 'msclkid') }} as has_msclkid
    from sessions

)

select
    {{ dbt_utils.generate_surrogate_key(['anonymous_id', 'landing.event_id']) }} as session_id,
    anonymous_id,
    session_number,
    session_started_at,
    session_ended_at,
    timestamp_diff(session_ended_at, session_started_at, second) as session_duration_seconds,
    event_count,
    -- click ids fill in missing utms (auto-tagged ads)
    coalesce(p_source, case when has_gclid then 'google' when has_msclkid then 'bing' end) as utm_source,
    coalesce(p_medium, case when has_gclid or has_msclkid then 'cpc' end) as utm_medium,
    utm_campaign,
    utm_content,
    utm_term,
    -- internal navigation (own domains) is not a referrer
    if(raw_referrer_host in unnest({{ own_domains_array() }}), null, raw_referrer_host) as referrer_host,
    landing.page_url as landing_url,
    landing.referrer_url as referrer_url
from parsed
