{{ config(alias='scd2_products', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 2 product dimension.   Guide: docs/stages/06-*.md
  Grain: one row per product VERSION.  Tracked: category, subcategory, department.  NOT tracked: list_price / unit_cost.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - BS-800 Bar Soap moves from Household to Personal Care on 10 Feb 2026.  Why are prices left out of the tracked set?  (Look at how often they change.)
    - The first version starts on the first snapshot day on which the sku appears.

  Check yourself:   make dbt-run M=scd2_products      then      make check STAGE=6
#}

select
    cast(null as text) as product_key,
    cast(null as text) as sku,
    cast(null as text) as product_name,
    cast(null as text) as category,
    cast(null as text) as subcategory,
    cast(null as text) as department,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to,
    cast(null as boolean) as is_current
where false
