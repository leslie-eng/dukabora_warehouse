{{ config(alias='branches', tags=['stage7']) }}

{# WORKED EXAMPLE.  Branch (3NF): county is a foreign key to edw.county; region is NOT stored here. #}

select
    branch_code,
    branch_name,
    town,
    county,                  -- FK -> edw.county
    branch_format,
    opened_date
from {{ ref('silver_erp_branches') }}
