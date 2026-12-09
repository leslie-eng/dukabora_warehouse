{{ config(alias='erp_branches', tags=['stage4']) }}

{#
  WORKED EXAMPLE (stage 4).  Silver keeps the same name as Bronze (<source>_<entity>) but the columns are
  typed and standardised.  Grain: one row per branch_code -- the latest version the ERP sent.
#}

with ranked as (

    select
        b.*,
        row_number() over (
            partition by upper(trim(branch_code))
            order by dwh_load_date desc, bronze_row_id desc
        ) as rn
    from {{ source('bronze', 'erp_branches') }} b

)

select
    upper(trim(branch_code))    as branch_code,
    trim(branch_name)           as branch_name,
    trim(town)                  as town,
    trim(county)                as county,
    trim(region)                as region,
    lower(trim("format"))       as branch_format,
    opened_on::date               as opened_date,
    dwh_batch_id,
    dwh_load_date
from ranked
where rn = 1
