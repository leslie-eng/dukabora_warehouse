{{ config(alias='scd4_customers_history', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 4 -- history table.   Guide: docs/stages/06-*.md
  Grain: one row per customer per county spell: (customer_id, county, effective_from, effective_to), effective_to inclusive, current spell ends 9999-12-31.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Part 2 of 2.  Same date rules as scd2_customers.

  Check yourself:   make dbt-run M=scd4_customers_history      then      make check STAGE=6
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as county,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to
where false
