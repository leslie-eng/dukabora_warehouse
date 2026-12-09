{{ config(alias='ecom_orders', tags=['stage8']) }}

{#
  EXERCISE (stage 8) -- Silver e-commerce orders (status history).   Guide: docs/stages/08-*.md
  Grain: one row per (order_id, status) -- every status change the shop sent, typed.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - The shop sends a new row every time an order changes status (change data capture).  Keep that history; do not collapse it here.
    - Empty strings become NULL; timestamps carry their +03:00 offset.

  Check yourself:   make dbt-run M=silver_ecom_orders      then      make check STAGE=8
#}

select
    cast(null as text) as order_id,
    cast(null as text) as customer_id,
    cast(null as text) as branch_code,
    cast(null as text) as status,
    cast(null as timestamptz) as placed_at,
    cast(null as timestamptz) as paid_at,
    cast(null as timestamptz) as dispatched_at,
    cast(null as timestamptz) as delivered_at,
    cast(null as date) as updated_date,
    cast(null as text) as dwh_batch_id
where false
