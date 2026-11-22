{# Weight a touchpoint earns under a scheme.
   scheme: column holding the scheme name
   n:      the touchpoint's 1-based position within the conversion's touchpoints
   c:      number of touchpoints for the conversion (0 means unattributed, weight 1)
   Add a scheme by adding a `when` here and listing it in the attribution_schemes var. #}
{% macro credit_weight(scheme, n, c) %}
  case
    when {{ c }} = 0 then 1.0
    when {{ scheme }} = 'first_touch' then if({{ n }} = 1, 1.0, 0.0)
    when {{ scheme }} = 'last_touch' then if({{ n }} = {{ c }}, 1.0, 0.0)
    when {{ scheme }} = 'equal_weight' then 1.0 / {{ c }}
    when {{ scheme }} = 'position_based' then
      case
        when {{ c }} = 1 then 1.0
        when {{ c }} = 2 then 0.5
        when {{ n }} = 1 or {{ n }} = {{ c }} then 0.4
        else 0.2 / ({{ c }} - 2)
      end
  end
{% endmacro %}

{% macro schemes_array() %}
  [{% for s in var('attribution_schemes') %}'{{ s }}'{{ ',' if not loop.last }}{% endfor %}]
{% endmacro %}
