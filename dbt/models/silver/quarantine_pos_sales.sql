{{ config(alias='pos_sales', schema='quarantine', tags=['stage4']) }}

{# Rows that failed validation, with the reasons. The POS support team reads this table. #}

select
    bronze_row_id,
    txn_id,
    failed_rules,
    dwh_batch_id,
    current_timestamp as quarantined_at
from {{ ref('silver_pos_sales_parsed') }}
where failed_rules <> ''
