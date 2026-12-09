{{ config(alias='product_category_history', schema='edw', tags=['stage7']) }}

{#
  EXERCISE (stage 7) -- EDW product category history.   Guide: docs/stages/07-*.md
  Grain: one row per (sku, category spell): effective_from / effective_to inclusive, current spell ends 9999-12-31.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Inmon keeps history in the EDW at atomic level.  Same date rules as the SCD lab.
    - category_name is a foreign key to edw.category -- note department is NOT repeated here.

  Check yourself:   make dbt-run M=edw_product_category_history      then      make check STAGE=7
#}

select
    cast(null as text) as sku,
    cast(null as text) as category_name,
    cast(null as date) as effective_from,
    cast(null as date) as effective_to
where false
