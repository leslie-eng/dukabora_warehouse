{{ config(alias='departments', tags=['stage7']) }}

{# WORKED EXAMPLE.  Product hierarchy, top level. #}

select distinct department as department_name
from {{ ref('silver_erp_products') }}
