{{ config(alias='products', tags=['stage7']) }}

{#
  WORKED EXAMPLE.  Product (3NF).  Only facts that depend on the sku alone live here.  The category is NOT here:
  it changes over time (BS-800, 10 Feb), so it belongs in edw.product_category_history, which is an exercise.
#}

with latest as (
    select *, row_number() over (partition by sku order by snapshot_date desc) as rn
    from {{ ref('silver_erp_products') }}
)
select sku, product_name, brand, pack_size, subcategory, is_perishable, is_vat_exempt
from latest
where rn = 1
