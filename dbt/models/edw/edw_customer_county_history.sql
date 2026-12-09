{{ config(alias='customer_county_history', schema='edw', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- EDW customer county history.   Guide: docs/stages/07-*.md
  Grain: one row per (customer_id, county spell).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - You wrote this logic in stage 6 -- here it is a normalised table instead of a dimension.

  Check yourself:   make dbt-run M=edw_customer_county_history      then      make check STAGE=7
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as county,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to
where false
