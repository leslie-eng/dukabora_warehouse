{{ config(alias='customers', schema='edw', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- EDW customer.   Guide: docs/stages/07-*.md
  Grain: one row per customer_id with the latest values of the attributes that do not need history.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Town and county are NOT here: where a customer lives changes, so it goes to edw.customer_county_history.

  Check yourself:   make dbt-run M=edw_customers      then      make check STAGE=7
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as full_name,
    cast(null as text) as phone_hash,
    cast(null as date) as birth_date,
    cast(null as text) as signup_channel,
    cast(null as boolean) as has_marketing_consent,
    cast(null as date) as created_date
where false
