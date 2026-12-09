{# Documented in unique_combination_of_columns.yml. #}
{% test unique_combination_of_columns(model, combination_of_columns, quote_columns=false) %}
    {%- if quote_columns -%}
        {%- set column_list = [] -%}
        {%- for column in combination_of_columns -%}
            {%- do column_list.append(adapter.quote(column)) -%}
        {%- endfor -%}
    {%- else -%}
        {%- set column_list = combination_of_columns -%}
    {%- endif -%}
    {{ return(adapter.dispatch('test_unique_combination_of_columns', 'dbt_cru_macros')(model, column_list)) }}
{% endtest %}

{% macro snowflake__test_unique_combination_of_columns(model, combination_of_columns) %}

with repeated_hashes as (
    select hash({{ combination_of_columns | join(', ') }}) as row_hash
    from {{ model }}
    group by all
    having count(*) > 1
)

select
    {{ combination_of_columns | join(',\n    ') }},
    count(*) as n_records
from {{ model }}
where hash({{ combination_of_columns | join(', ') }}) in (select row_hash from repeated_hashes)
group by all
having count(*) > 1

{% endmacro %}

{% macro clickhouse__test_unique_combination_of_columns(model, combination_of_columns) %}

select
    {{ combination_of_columns | join(',\n    ') }},
    count() + 1 as n_records
from (
    select
        {{ combination_of_columns | join(',\n        ') }},
        toString(tuple({{ combination_of_columns | join(', ') }})) as _dbt_cru_key,
        lagInFrame(_dbt_cru_key) over (
            order by {{ combination_of_columns | join(', ') }}, _dbt_cru_key
            rows between 1 preceding and current row
        ) as _dbt_cru_prev_key
    from {{ model }}
)
where _dbt_cru_key = _dbt_cru_prev_key
group by all

{% endmacro %}

{% macro default__test_unique_combination_of_columns(model, combination_of_columns) %}

select
    {{ combination_of_columns | join(',\n    ') }},
    count(*) as n_records
from {{ model }}
group by
    {{ combination_of_columns | join(',\n    ') }}
having count(*) > 1

{% endmacro %}
