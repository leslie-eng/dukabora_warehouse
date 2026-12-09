{{ config(alias='receipt_lines', schema='edw', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- EDW receipt line.   Guide: docs/stages/07-*.md
  Grain: one row per (receipt_number, line_number).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - 3NF test: no column here may describe the receipt (branch, sold_at, payment, customer).

  Check yourself:   make dbt-run M=edw_receipt_lines      then      make check STAGE=7
#}

select
    cast(null as text) as receipt_number,
    cast(null as integer) as line_number,
    cast(null as text) as sku,
    cast(null as integer) as quantity,
    cast(null as numeric(12, 2)) as net_amount,
    cast(null as boolean) as is_promotion,
    cast(null as boolean) as is_return
where false
