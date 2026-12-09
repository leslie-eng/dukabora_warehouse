{{ config(alias='receipts', schema='edw', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- EDW receipt (header).   Guide: docs/stages/07-*.md
  Grain: one row per receipt_number.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Facts about the receipt as a whole live here and ONLY here (branch, time, payer, channel) -- not on each line.
    - customer_id is found through phone_hash; NULL for anonymous shoppers.

  Check yourself:   make dbt-run M=edw_receipts      then      make check STAGE=7
#}

select
    cast(null as text) as receipt_number,
    cast(null as text) as branch_code,
    cast(null as timestamptz) as sold_at,
    cast(null as text) as customer_id,
    cast(null as text) as payment_method,
    cast(null as text) as channel
where false
