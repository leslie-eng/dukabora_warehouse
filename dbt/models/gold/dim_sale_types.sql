{{ config(alias='dim_sale_types', tags=['stage5']) }}

{#
  EXERCISE (stage 5) -- Payment junk dimension.   Guide: docs/stages/05-*.md
  Grain: one row per distinct combination of (payment_method, channel, is_promotion, is_return) plus the unknown member '-1'.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - A junk dimension parks several low-cardinality flags in one small table so the fact carries one key, not four.
    - Build it from the distinct combinations present in {{ ref('silver_pos_sales') }}.

  Check yourself:   make dbt-run M=dim_sale_types      then      make check STAGE=5
#}

select
    cast(null as text) as sale_type_key,
    cast(null as text) as payment_method,
    cast(null as text) as channel,
    cast(null as boolean) as is_promotion,
    cast(null as boolean) as is_return
where false
