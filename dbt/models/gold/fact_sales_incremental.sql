{{ config(alias='fact_sales_incremental', tags=['stage10']) }}

{#
  EXERCISE (stage 10) -- Incremental sales fact.   Guide: docs/stages/10-*.md
  Grain: same grain and columns as gold.fact_sales, plus dwh_load_date -- but built INCREMENTALLY.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - materialized='incremental', unique_key='txn_id'.  Choose a strategy (delete+insert is fine on this engine) and say why.
    - Filter on WHEN THE ROW ARRIVED (dwh_load_date), not on sold_at: late POS lines arrive days after they were sold.
    - Running it twice must change nothing.  Running it after loading new days must match a full rebuild of gold.fact_sales.

  Check yourself:   make dbt-run M=fact_sales_incremental      then      make check STAGE=10
#}

select
    cast(null as text) as txn_id,
    cast(null as text) as receipt_number,
    cast(null as integer) as line_number,
    cast(null as integer) as sold_date_key,
    cast(null as text) as branch_key,
    cast(null as text) as product_key,
    cast(null as text) as customer_key,
    cast(null as text) as sale_type_key,
    cast(null as timestamptz) as sold_at,
    cast(null as integer) as quantity,
    cast(null as numeric(12, 2)) as net_amount,
    cast(null as timestamptz) as dwh_load_date
where false
