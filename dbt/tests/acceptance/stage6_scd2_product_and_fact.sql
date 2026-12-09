{{ config(tags=['stage6', 'acceptance']) }}
{#
  Type 2 for products (BS-800 recategorised on 10 Feb 2026) and the fact joined as-of the sale date.
  One row per FAILED check; empty = pass.
#}

with p as (select * from {{ ref('scd2_products') }}),
     f as (select * from {{ ref('fact_sales_as_was') }}),
     s as (select * from {{ ref('silver_pos_sales') }})

select 'scd2_products: BS-800 must have two versions, Household/Home then Personal Care/Health & Beauty from 2026-02-10' as failed_check,
       count(*)::text as detail
from (
    select
        count(*)                                                    as n,
        max(department) filter (where effective_to = date '2026-02-09')       as old_dept,
        max(department) filter (where effective_from = date '2026-02-10')     as new_dept
    from p where sku = 'BS-800'
) x
where n <> 2 or old_dept is distinct from 'Home' or new_dept is distinct from 'Health & Beauty'
having count(*) > 0

union all
select 'scd2_products: price changes must NOT create versions (only BS-800 changes category)', count(*)::text
from (select sku from p group by 1 having count(*) > 1) x
having count(*) <> 1

union all
select 'fact_sales_as_was: row count differs from silver_pos_sales (join dropped or duplicated rows?)',
       (select count(*) from f)::text || ' vs ' || (select count(*) from s)::text
where (select count(*) from f) <> (select count(*) from s)

union all
select 'fact_sales_as_was: txn_id not unique (overlapping versions fan out the join)', count(*)::text
from (select txn_id from f group by 1 having count(*) > 1) x having count(*) > 0

union all
select 'fact_sales_as_was: BS-800 revenue split by department as it was must match Silver around 10 Feb',
       'expected before=' || b.before_amt::text || ' after=' || b.after_amt::text
from (
    select
        coalesce(sum(net_amount) filter (where sold_date <  date '2026-02-10'), 0) as before_amt,
        coalesce(sum(net_amount) filter (where sold_date >= date '2026-02-10'), 0) as after_amt
    from s where sku = 'BS-800'
) b
where (
    select coalesce(sum(f.net_amount), 0) from f join p on p.product_key = f.product_key_as_was
    where p.sku = 'BS-800' and p.department = 'Home'
) <> b.before_amt
or (
    select coalesce(sum(f.net_amount), 0) from f join p on p.product_key = f.product_key_as_was
    where p.sku = 'BS-800' and p.department = 'Health & Beauty'
) <> b.after_amt

union all
select 'fact_sales_as_was: Amina via the version key must split 7,700 Nairobi / 7,900 Mombasa',
       coalesce(sum(f.net_amount) filter (where c.county = 'Nairobi'), 0)::text || ' / ' ||
       coalesce(sum(f.net_amount) filter (where c.county = 'Mombasa'), 0)::text
from f join {{ ref('scd2_customers') }} c on c.customer_key = f.customer_key_as_was
where c.customer_id = 'C1001'
having coalesce(sum(f.net_amount) filter (where c.county = 'Nairobi'), 0) <> 7700
    or coalesce(sum(f.net_amount) filter (where c.county = 'Mombasa'), 0) <> 7900
