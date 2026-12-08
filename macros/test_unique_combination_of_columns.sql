{#
  Same check as dbt_utils.unique_combination_of_columns, built for large tables.
  Returns one row per combination of the columns that occurs more than once, with
  n_records = how many rows share it. Nulls count as a value.

  Each engine runs its own method (adapter.dispatch):
  - snowflake: groups on hash() of the columns, then groups the real columns only
    for rows whose hash repeats. Exact: a hash collision cannot make it fail.
  - clickhouse: sorts by the columns and compares each row with the one before.
    No hashing: the hash form does not fit in memory on large ClickHouse tables.
  - default: plain group by, as dbt_utils.

  Usage:
    data_tests:
      - dbt_cru_macros.unique_combination_of_columns:
          arguments:
            combination_of_columns:
              - col_a
              - col_b
#}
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
    group by 1
    having count(*) > 1
)

select
    {{ combination_of_columns | join(',\n    ') }},
    count(*) as n_records
from {{ model }}
where hash({{ combination_of_columns | join(', ') }}) in (select row_hash from repeated_hashes)
group by
    {{ combination_of_columns | join(',\n    ') }}
having count(*) > 1

{% endmacro %}

{% macro clickhouse__test_unique_combination_of_columns(model, combination_of_columns) %}

select
    {{ combination_of_columns | join(',\n    ') }},
    count() + 1 as n_records
from (
    select
        {{ combination_of_columns | join(',\n        ') }},
        tuple({{ combination_of_columns | join(', ') }}) as _dbt_cru_key,
        lagInFrame(tuple({{ combination_of_columns | join(', ') }})) over w as _dbt_cru_prev_key,
        row_number() over w as _dbt_cru_rn
    from {{ model }}
    window w as (
        order by {{ combination_of_columns | join(', ') }}
        rows between 1 preceding and current row
    )
)
where
    _dbt_cru_rn > 1
    and (
        isNotDistinctFrom(_dbt_cru_key, _dbt_cru_prev_key)
        or toString(_dbt_cru_key) = toString(_dbt_cru_prev_key)
    )
group by
    {{ combination_of_columns | join(',\n    ') }}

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
