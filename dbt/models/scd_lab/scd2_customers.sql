{{ config(alias='scd2_customers', schema='scd_lab', tags=['stage6']) }}

{#
  EXERCISE (stage 6) -- SCD Type 2 -- a row per version.   Guide: docs/stages/06-*.md
  Grain: one row per customer VERSION.  Tracked attributes: town, county, loyalty_tier.  full_name and phone_hash are Type 1 (always the latest value).

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - A new version starts on the snapshot day on which a tracked attribute differs from the day before.
    - The first version starts on the earlier of the customer's sign-up date and the first snapshot we hold (as the guide's Part 8 table does).
    - effective_to is INCLUSIVE: the day before the next version starts; the current version ends on 9999-12-31.
    - customer_key = {{ surrogate_key(['customer_id', 'effective_from']) }} -- one key per version.
    - Mind the upper-case CRM day: if Silver is not standardised you will invent two phantom versions per customer.

  Check yourself:   make dbt-run M=scd2_customers      then      make check STAGE=6
#}

select
    cast(null as text) as customer_key,
    cast(null as text) as customer_id,
    cast(null as text) as full_name,
    cast(null as text) as phone_hash,
    cast(null as text) as town,
    cast(null as text) as county,
    cast(null as text) as loyalty_tier,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to,
    cast(null as boolean) as is_current
where false
