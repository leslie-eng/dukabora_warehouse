{{ config(alias='scd3_customers', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 3 -- previous-value column.   Guide: docs/stages/06-*.md
  Grain: one row per customer_id: current_county, previous_county (NULL if never moved) and the date of the last move.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Only ONE step of history is kept: a second move overwrites previous_county.

  Check yourself:   make dbt-run M=scd3_customers      then      make check STAGE=6
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as phone_hash,
    cast(null as text) as current_county,
    cast(null as text) as previous_county,
    cast(null as date) as county_changed_date
where false
