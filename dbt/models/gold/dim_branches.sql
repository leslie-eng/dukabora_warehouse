{{ config(alias='dim_branches', tags=['stage5']) }}

{#
  WORKED EXAMPLE (stage 5).  One row per branch, Type 1 (overwrite): branch attributes change so rarely
  that history is not worth carrying (decide this per attribute -- stage 6 shows how).
  Surrogate key = hash of the business key, so it never changes between rebuilds (Appendix B pitfall 3).
#}

select
    {{ surrogate_key(['branch_code']) }}     as branch_key,
    branch_code,
    branch_name,
    town,
    county,
    region,
    branch_format,
    opened_date
from {{ ref('silver_erp_branches') }}

union all

select '-1', 'UNKNOWN', 'Unknown branch', null, null, null, null, null::date
