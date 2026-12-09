{{ config(alias='dim_customers', tags=['stage5']) }}

{#
  EXERCISE (stage 5) -- Customer dimension (Type 1 for now).   Guide: docs/stages/05-*.md
  Grain: one row per customer_id -- the latest CRM values -- plus the unknown member customer_key = '-1' (anonymous shopper).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Region comes from the ref_county_region seed ({{ ref('ref_county_region') }}).
    - phone_hash stays -- it is how POS receipts find their customer.  Raw phone numbers never reach Gold.

  Check yourself:   make dbt-run M=dim_customers      then      make check STAGE=5
#}

select
    cast(null as text) as customer_key,
    cast(null as text) as customer_id,
    cast(null as text) as full_name,
    cast(null as text) as phone_hash,
    cast(null as text) as town,
    cast(null as text) as county,
    cast(null as text) as region,
    cast(null as text) as loyalty_tier,
    cast(null as boolean) as has_marketing_consent,
    cast(null as text) as signup_channel,
    cast(null as date) as created_date
where false
