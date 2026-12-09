{{ config(alias='pos_sales', tags=['stage4']) }}

{# Clean, conformed POS lines. Grain: one row per txn_id (a receipt line). #}

select
    bronze_row_id, txn_id, receipt_number, line_number, branch_code, sold_at, sold_date, sku,
    quantity, net_amount, phone_hash, payment_method, channel, is_promotion, is_return,
    dwh_batch_id, dwh_load_date
from {{ ref('silver_pos_sales_parsed') }}
where failed_rules = ''
