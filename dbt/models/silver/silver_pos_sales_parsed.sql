{{ config(alias='pos_sales_parsed', materialized='view', tags=['stage4']) }}

{#
  WORKED EXAMPLE (stage 4): Bronze -> Silver for the POS feed, following Part 12.4 and appendix A.6
  of the module.  This view does the cleaning and attaches the list of validation rules each row fails.
  Two thin models then split it:

      silver.pos_sales              rows that fail no rule
      quarantine.pos_sales             rows that fail at least one (never silently dropped!)

  Steps, in order:
    1. De-duplicate on txn_id (keep the first copy ever received -- this also removes cross-batch repeats)
    2. Convert types      qty -> integer, 'KES 1,150.00' -> numeric, text timestamps -> timestamptz
    3. Standardise        branch upper-case, payment labels, one timezone (East Africa Time)
    4. Pseudonymise       phone -> E.164 -> salted hash (the raw number never leaves Bronze)
    5. Validate           branch present + known, quantity > 0 unless it is a flagged return,
                          payment in the controlled list, SKU exists in the product master
#}

with deduped as (

    select *
    from (
        select
            b.*,
            row_number() over (partition by txn_id order by dwh_load_date, bronze_row_id) as rn
        from {{ source('bronze', 'pos_sales') }} b
    ) x
    where rn = 1

),

parsed as (

    select
        bronze_row_id,
        txn_id,
        receipt_number,
        nullif(trim(line_number), '')::integer                              as line_number,
        nullif(upper(trim(branch)), '')                                     as branch_code,
        -- two POS vendors: ISO timestamps, and DAY-first dd/mm/yyyy (documented convention)
        (case
            when sold_at ~ '^\d{2}/\d{2}/\d{4}'
                then to_timestamp(sold_at, 'DD/MM/YYYY HH24:MI')::timestamp
            else sold_at::timestamp
         end) at time zone 'Africa/Nairobi'                                 as sold_at,
        upper(trim(sku))                                                    as sku,
        qty::integer                                                        as quantity,
        regexp_replace(amount, '[^0-9.-]', '', 'g')::numeric(12, 2)         as net_amount,
        {{ phone_hash('phone') }}                                           as phone_hash,
        upper(trim(payment))                                                as payment_method,
        upper(trim(channel))                                                as channel,
        (upper(trim(promo)) = 'Y')                                          as is_promotion,
        (upper(trim(coalesce(return_flag, ''))) = 'Y')                      as is_return,
        dwh_batch_id,
        dwh_load_date
    from deduped

)

select
    p.*,
    (p.sold_at at time zone 'Africa/Nairobi')::date                         as sold_date,
    -- comma-separated list of failed rules ('' = clean); plain text keeps it portable to Redshift
    array_to_string(array[
        case when p.branch_code is null                                          then 'branch_missing' end,
        case when p.branch_code is not null and br.branch_code is null           then 'branch_unknown' end,
        case when p.quantity <= 0 and not p.is_return                            then 'negative_qty_without_return' end,
        case when p.payment_method not in ('MPESA', 'CASH', 'CARD', 'POINTS')    then 'payment_invalid' end,
        case when pr.sku is null                                                 then 'sku_unknown' end
    ], ',')                                                                 as failed_rules
from parsed p
left join {{ ref('silver_erp_branches') }} br on br.branch_code = p.branch_code
left join (select distinct sku from {{ ref('silver_erp_products') }}) pr on pr.sku = p.sku
