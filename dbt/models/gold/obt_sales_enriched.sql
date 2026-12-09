{{ config(alias='obt_sales_enriched', tags=['stage11']) }}

{#
  EXERCISE (stage 11) -- One Big Table (OBT) of enriched sales.   Guide: docs/stages/11-*.md
  Grain: one row per receipt line, with the star's attributes flattened onto it.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Flatten gold.fact_sales and its dimensions.  Use joins that cannot drop rows (every key resolves, thanks to the unknown members).
    - You will compare this with the star in stage 11: storage, query speed, and what happens when a dimension changes.

  Check yourself:   make dbt-run M=obt_sales_enriched      then      make check STAGE=11
#}

select
    cast(null as text) as txn_id,
    cast(null as text) as receipt_number,
    cast(null as date) as sold_date,
    cast(null as text) as year_month,
    cast(null as text) as branch_name,
    cast(null as text) as branch_county,
    cast(null as text) as product_name,
    cast(null as text) as category,
    cast(null as text) as department,
    cast(null as text) as customer_county,
    cast(null as text) as loyalty_tier,
    cast(null as text) as payment_method,
    cast(null as text) as channel,
    cast(null as integer) as quantity,
    cast(null as numeric(12, 2)) as net_amount
where false
