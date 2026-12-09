{{ config(alias='dim_customers_safe', tags=['stage9']) }}

{#
  EXERCISE (stage 9) -- Analyst-safe customer view.   Guide: docs/stages/09-*.md
  Grain: one row per customer -- the same customers as gold.dim_customers, minus everything personal.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Make it a VIEW (materialized='view') so it can never drift from dim_customers.
    - Data minimisation: no name, no phone_hash, no customer_id -- an analyst counting customers only needs customer_key.
    - Your analyst role (stage 9 script) is granted this view and NOT gold.dim_customers.

  Check yourself:   make dbt-run M=dim_customers_safe      then      make check STAGE=9
#}

select
    cast(null as text) as customer_key,
    cast(null as text) as county,
    cast(null as text) as region,
    cast(null as text) as loyalty_tier,
    cast(null as text) as signup_channel,
    cast(null as date) as created_date
where false
