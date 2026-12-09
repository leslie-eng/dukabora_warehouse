{{ config(alias='fact_sales_as_was', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- Fact re-pointed at the Type 2 dimensions.   Guide: docs/stages/06-*.md
  Grain: one row per POS receipt line, EXACTLY as many as silver_pos_sales.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Join customers through phone_hash and products through sku, picking the version whose range contains sold_date.
    - Unmatched lines get '-1'.  Check you did not lose rows (inner join) or duplicate them (overlapping ranges).

  Check yourself:   make dbt-run M=fact_sales_as_was      then      make check STAGE=6
#}

select
    cast(null as text) as txn_id,
    cast(null as date) as sold_date,
    cast(null as text) as customer_key_as_was,
    cast(null as text) as product_key_as_was,
    cast(null as numeric(12, 2)) as net_amount
where false
