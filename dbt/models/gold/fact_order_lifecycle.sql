{{ config(alias='fact_order_lifecycle', tags=['stage8']) }}

{#
  EXERCISE (stage 8) -- Accumulating snapshot fact: order lifecycle.   Guide: docs/stages/08-*.md
  Grain: one row per order, UPDATED as the order moves placed -> paid -> dispatched -> delivered.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - One row per order, built from the LATEST status row of each order in silver_ecom_orders.
    - A milestone not reached yet gets date key -1 (the unknown member) and a NULL duration -- the row is filled in as the order progresses.
    - Durations are in hours, one decimal place, between consecutive milestones (East Africa Time dates for the keys).
    - order_value and line_count come from silver_ecom_order_lines.

  Check yourself:   make dbt-run M=fact_order_lifecycle      then      make check STAGE=8
#}

select
    cast(null as text) as order_id,
    cast(null as text) as customer_key,
    cast(null as text) as branch_key,
    cast(null as integer) as placed_date_key,
    cast(null as integer) as paid_date_key,
    cast(null as integer) as dispatched_date_key,
    cast(null as integer) as delivered_date_key,
    cast(null as numeric(12, 1)) as hours_placed_to_paid,
    cast(null as numeric(12, 1)) as hours_paid_to_dispatched,
    cast(null as numeric(12, 1)) as hours_dispatched_to_delivered,
    cast(null as text) as current_status,
    cast(null as numeric(12, 2)) as order_value,
    cast(null as integer) as line_count
where false
