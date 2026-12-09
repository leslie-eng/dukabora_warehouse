{{ config(tags=['stage4', 'acceptance']) }}
{#
  Acceptance test, stage 4.  It returns one row per FAILED check; an empty result means you passed.
  The check name tells you what to look at.
#}

with crm as (select * from {{ ref('silver_crm_customers') }}),
     inv as (select * from {{ ref('silver_inv_stock_levels') }})

select 'crm: model is empty (not built yet?)' as failed_check, count(*)::text as detail
from crm having count(*) = 0

union all
select 'crm: grain broken, more than one row per customer per snapshot day', count(*)::text
from (select customer_id, snapshot_date from crm group by 1, 2 having count(*) > 1) x having count(*) > 0

union all
select 'crm: a raw phone column survived (only phone_hash may exist)', string_agg(column_name, ', ')
from information_schema.columns
where table_schema = 'silver' and table_name = 'crm_customers'
  and column_name like '%phone%' and column_name <> 'phone_hash'
having count(*) > 0

union all
select 'crm: text not standardised (county or name still upper-case on some days)', count(*)::text
from crm where county <> initcap(county) or full_name <> initcap(full_name) having count(*) > 0

union all
select 'crm: Amina (C1001) should be in Nairobi on 14 Mar and in Mombasa on 15 Mar', count(*)::text
from (
    select
        max(county) filter (where snapshot_date = date '2026-03-14') as before_move,
        max(county) filter (where snapshot_date = date '2026-03-15') as after_move
    from crm where customer_id = 'C1001'
) a
where coalesce(before_move, '') <> 'Nairobi' or coalesce(after_move, '') <> 'Mombasa'
having count(*) > 0

union all
select 'crm: C1002 name correction (Brian) not visible on 3 Feb', count(*)::text
from crm where customer_id = 'C1002' and snapshot_date = date '2026-02-03' and full_name <> 'Brian Otieno'
having count(*) > 0

union all
select 'inv: model is empty (not built yet?)', count(*)::text from inv having count(*) = 0

union all
select 'inv: grain broken, more than one row per snapshot day, branch and sku', count(*)::text
from (select snapshot_date, branch_code, sku from inv group by 1, 2, 3 having count(*) > 1) x having count(*) > 0

union all
select 'inv: a branch_code is not in silver.erp_branches', count(*)::text
from inv i left join {{ ref('silver_erp_branches') }} b on b.branch_code = i.branch_code
where b.branch_code is null having count(*) > 0

union all
select 'inv: wrong number of snapshot days (expected 120 days of data)', count(distinct snapshot_date)::text
from inv having count(distinct snapshot_date) <> 120
