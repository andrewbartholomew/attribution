{# Point adapters at demo seeds or at the client's real raw tables.
   For a real client, declare the tables in models/adapters/_sources.yml. #}
{% macro raw(name) %}
  {%- if var('use_demo_data', true) -%}
    {{ ref('raw_' ~ name) }}
  {%- else -%}
    {{ source('raw', name) }}
  {%- endif -%}
{% endmacro %}
