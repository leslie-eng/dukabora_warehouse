{{ config(alias='scd4_customers_current', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 4 -- current table.   Guide: docs/stages/06-*.md
  Grain: one row per customer_id with CURRENT county (the main dimension stays small and simple).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Part 1 of 2; part 2 is scd4_customers_history.

  Check yourself:   make dbt-run M=scd4_customers_current      then      make check STAGE=6
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as phone_hash,
    cast(null as text) as county
where false
