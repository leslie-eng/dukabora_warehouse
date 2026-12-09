{{ config(alias='inv_stock_levels', tags=['stage4']) }}

{#
  EXERCISE (stage 4) -- Silver inventory snapshots.   Guide: docs/stages/04-*.md
  Grain: one row per (snapshot_date, branch_code, sku).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Cast every TEXT column to its proper type; upper-case and trim the codes.
    - Source: {{ source('bronze', 'inv_stock_levels') }}.

  Check yourself:   make dbt-run M=silver_inv_stock_levels      then      make check STAGE=4
#}

select
    cast(null as date) as snapshot_date,
    cast(null as text) as branch_code,
    cast(null as text) as sku,
    cast(null as integer) as qty_on_hand,
    cast(null as numeric(12, 2)) as unit_cost,
    cast(null as text) as dwh_batch_id
where false
