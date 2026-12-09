{{ config(alias='scd0_customers', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 0 -- retain the original value.   Guide: docs/stages/06-*.md
  Grain: one row per customer_id; county = the FIRST county we ever saw (it never changes afterwards).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Source: {{ ref('silver_crm_customers') }} (daily snapshots).  Think: what is 'original' when our history starts on 1 Jan 2026?

  Check yourself:   make dbt-run M=scd0_customers      then      make check STAGE=6
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as phone_hash,
    cast(null as text) as county
where false
