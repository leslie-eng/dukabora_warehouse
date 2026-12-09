{{ config(alias='fact_inventory_daily', tags=['stage8']) }}

{#
  EXERCISE (stage 8) -- Periodic snapshot fact: inventory.   Guide: docs/stages/08-*.md
  Grain: one row per (snapshot day, branch, product).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - A PERIODIC snapshot records a state on a schedule, whether or not anything moved.
    - qty_on_hand is SEMI-ADDITIVE: add it across branches and products, never across days (use the last day, or an average).
    - stock_value = qty_on_hand * unit_cost.

  Check yourself:   make dbt-run M=fact_inventory_daily      then      make check STAGE=8
#}

select
    cast(null as integer) as snapshot_date_key,
    cast(null as text) as branch_key,
    cast(null as text) as product_key,
    cast(null as integer) as qty_on_hand,
    cast(null as numeric(12, 2)) as unit_cost,
    cast(null as numeric(12, 2)) as stock_value
where false
