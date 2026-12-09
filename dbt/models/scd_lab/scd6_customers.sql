{{ config(alias='scd6_customers', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 6 -- hybrid 1 + 2 + 3.   Guide: docs/stages/06-*.md
  Grain: one row per county VERSION, each carrying historical_county (as at that version) AND current_county (same value on every version of the customer).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Track county only here.  When the customer moves again, current_county changes on ALL of their rows.

  Check yourself:   make dbt-run M=scd6_customers      then      make check STAGE=6
#}

select
    cast(null as text) as customer_key,
    cast(null as text) as customer_id,
    cast(null as text) as phone_hash,
    cast(null as text) as historical_county,
    cast(null as text) as current_county,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to,
    cast(null as boolean) as is_current
where false
