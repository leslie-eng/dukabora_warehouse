{{ config(alias='fact_sales', tags=['stage5']) }}

{#
  EXERCISE (stage 5) -- Sales fact.   Guide: docs/stages/05-*.md
  Grain: one row per POS receipt line (txn_id).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - txn_id, receipt_number and line_number are degenerate dimensions: they live on the fact, with no table of their own.
    - Look every key up in its dimension; when the lookup fails, use the unknown member '-1' -- never leave a NULL key.
    - Customers are found through phone_hash.  Anonymous shoppers (no phone, or an unrecognised one) get '-1'.

  Check yourself:   make dbt-run M=fact_sales      then      make check STAGE=5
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
    cast(null as numeric(12, 2)) as net_amount
where false
