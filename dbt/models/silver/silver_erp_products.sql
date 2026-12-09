{{ config(alias='erp_products', tags=['stage4']) }}

{#
  WORKED EXAMPLE (stage 4).  The ERP re-sends the whole product master every day and we keep every
  daily copy in Bronze.  Silver keeps that shape on purpose:

      grain = one row per (sku, snapshot_date)

  Why?  Because history (e.g. BS-800 moving from Household to Personal Care on 2026-02-10) can only be
  rebuilt if Silver still knows what each day looked like.  Stage 6 turns these daily copies into a
  Type 2 dimension.
#}

with typed as (

    select
        upper(trim(sku))                        as sku,
        trim(product_name)                      as product_name,
        trim(brand)                             as brand,
        trim(pack_size)                         as pack_size,
        trim(category)                          as category,
        trim(subcategory)                       as subcategory,
        trim(department)                        as department,
        unit_cost::numeric(12, 2)               as unit_cost,
        list_price::numeric(12, 2)              as list_price,
        (upper(trim(is_perishable)) = 'Y')      as is_perishable,
        (upper(trim(is_vat_exempt)) = 'Y')      as is_vat_exempt,
        {{ batch_date('dwh_batch_id') }}        as snapshot_date,
        dwh_batch_id,
        dwh_load_date,
        bronze_row_id
    from {{ source('bronze', 'erp_products') }}

),

dedup as (

    select
        *,
        row_number() over (partition by sku, snapshot_date order by dwh_load_date desc, bronze_row_id desc) as rn
    from typed

)

select
    sku, product_name, brand, pack_size, category, subcategory, department,
    unit_cost, list_price, is_perishable, is_vat_exempt,
    snapshot_date, dwh_batch_id, dwh_load_date
from dedup
where rn = 1
