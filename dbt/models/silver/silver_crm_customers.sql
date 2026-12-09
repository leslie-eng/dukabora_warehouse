{{ config(alias='crm_customers', tags=['stage4']) }}

{#
  EXERCISE (stage 4) -- Silver CRM customers.   Guide: docs/stages/04-*.md
  Grain: one row per (customer_id, snapshot_date) -- the CRM re-sends every member every day.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Standardise text (trim, consistent case) -- one day's extract arrives in capitals.
    - The raw phone number must NOT survive: output phone_hash only (use the phone_hash macro).
    - Keep one row per customer per snapshot day, de-duplicating on that grain.
    - Source: {{ source('bronze', 'crm_customers') }}.  Model the pattern on silver_erp_products.

  Check yourself:   make dbt-run M=silver_crm_customers      then      make check STAGE=4
#}

select
    cast(null as text) as customer_id,
    cast(null as text) as full_name,
    cast(null as text) as phone_hash,
    cast(null as text) as town,
    cast(null as text) as county,
    cast(null as text) as loyalty_tier,
    cast(null as boolean) as has_marketing_consent,
    cast(null as date) as birth_date,
    cast(null as text) as signup_channel,
    cast(null as date) as created_date,
    cast(null as date) as snapshot_date,
    cast(null as text) as dwh_batch_id
where false
