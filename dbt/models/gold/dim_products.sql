{{ config(alias='dim_products', tags=['stage5']) }}

{#
  EXERCISE (stage 5) -- Product dimension (Type 1 for now).   Guide: docs/stages/05-*.md
  Grain: one row per sku -- the latest product-master values -- plus the unknown member product_key = '-1'.

  This file is a typed, EMPTY skeleton: it builds, but returns no rows, so the acceptance tests are red.
  Replace the select below with your own SQL, keeping these column names and types.
    - Silver keeps a daily copy of the product master; pick the latest per sku.
    - product_key = {{ surrogate_key(['sku']) }}.  Add the unknown member as in dim_branches (key '-1', sku 'UNKNOWN').
    - Stage 6 will turn this into a Type 2 dimension -- leave room for it.

  Check yourself:   make dbt-run M=dim_products      then      make check STAGE=5
#}

select
    cast(null as text) as product_key,
    cast(null as text) as sku,
    cast(null as text) as product_name,
    cast(null as text) as brand,
    cast(null as text) as pack_size,
    cast(null as text) as category,
    cast(null as text) as subcategory,
    cast(null as text) as department,
    cast(null as boolean) as is_perishable,
    cast(null as boolean) as is_vat_exempt
where false
