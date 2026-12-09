{{ config(alias='categories', tags=['stage7']) }}

{# WORKED EXAMPLE.  A category belongs to exactly one department (checked in the Silver data), so the
   department is stored HERE and not on the product. #}

select distinct
    category   as category_name,
    department as department_name       -- FK -> edw.department
from {{ ref('silver_erp_products') }}
