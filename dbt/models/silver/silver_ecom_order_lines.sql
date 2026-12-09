{{ config(alias='ecom_order_lines', tags=['stage8']) }}

{#
  EXERCISE (stage 8) -- Silver e-commerce order lines.   Guide: docs/stages/08-*.md
  Grain: one row per (order_id, line_number).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.


  Check yourself:   make dbt-run M=silver_ecom_order_lines      then      make check STAGE=8
#}

select
    cast(null as text) as order_id,
    cast(null as integer) as line_number,
    cast(null as text) as sku,
    cast(null as integer) as quantity,
    cast(null as numeric(12, 2)) as net_amount,
    cast(null as text) as dwh_batch_id
where false
