{# Lower-cased value of a utm query parameter, or null. #}
{% macro utm_param(url, param) %}
  lower(nullif(regexp_extract({{ url }}, r'[?&]utm_{{ param }}=([^&#]+)'), ''))
{% endmacro %}

{# True when the url carries the named query parameter (e.g. gclid). #}
{% macro has_url_param(url, param) %}
  regexp_contains({{ url }}, r'[?&]{{ param }}=')
{% endmacro %}

{# Host of a url without the www. prefix, lower-cased. #}
{% macro url_host(url) %}
  regexp_replace(lower(net.host({{ url }})), r'^www\.', '')
{% endmacro %}

{# Registered domain of a host (subdomains stripped). Approximate, not a full PSL parser. #}
{% macro registered_domain(host) %}
  case
    when {{ host }} is null then null
    when regexp_contains({{ host }}, r'\.(co|com|gov|org|net|ac|edu)\.[a-z]{2}$')
      then regexp_extract({{ host }}, r'([^.]+\.(?:co|com|gov|org|net|ac|edu)\.[a-z]{2})$')
    else regexp_extract({{ host }}, r'([^.]+\.[^.]+)$')
  end
{% endmacro %}

{# Render the own_domains var as a BigQuery array literal. #}
{% macro own_domains_array() %}
  [{% for d in var('own_domains') %}'{{ d }}'{{ ',' if not loop.last }}{% endfor %}]
{% endmacro %}
