{{ config(alias='edw_vs_kimball_reconciliation', schema='mart_sales', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- Reconciliation: Kimball vs Inmon vs the independent mart.   Guide: docs/stages/07-*.md
  Grain: one row per year_month.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - kimball_revenue from gold.fact_sales + dim_date; edw_revenue from your dependent mart; independent_revenue from mart_finance.agg_monthly_revenue_independent.
    - The two architectures should agree to the cent; the independent mart should not.  Explain why in your design journal.

  Check yourself:   make dbt-run M=edw_vs_kimball_reconciliation      then      make check STAGE=7
#}

select
    cast(null as text) as year_month,
    cast(null as numeric(12, 2)) as kimball_revenue,
    cast(null as numeric(12, 2)) as edw_revenue,
    cast(null as numeric(12, 2)) as independent_revenue,
    cast(null as numeric(12, 2)) as edw_minus_kimball,
    cast(null as numeric(12, 2)) as independent_minus_kimball
where false
