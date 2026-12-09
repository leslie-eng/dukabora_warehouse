{{ config(alias='agg_monthly_sales_by_county', schema='mart_sales', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- Dependent mart: sales by county and month.   Guide: docs/stages/07-*.md
  Grain: one row per (year_month, county); county = the county of the BRANCH that made the sale.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - A dependent mart reads ONLY from the EDW -- never from Silver or Bronze.  (A test inspects the lineage.)
    - year_month = 'YYYY-MM' in East Africa Time.  receipts = distinct receipt_number.

  Check yourself:   make dbt-run M=agg_monthly_sales_by_county      then      make check STAGE=7
#}

select
    cast(null as text) as year_month,
    cast(null as text) as county,
    cast(null as numeric(12, 2)) as revenue,
    cast(null as integer) as units,
    cast(null as integer) as receipts
where false
