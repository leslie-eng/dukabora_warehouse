{{ config(tags=['stage5', 'acceptance']) }}
{#
  Acceptance test, stage 5: the Kimball star must agree with Silver, line for line and rupee for rupee.
  One row per FAILED check; empty = pass.
#}

with f as (select * from {{ ref('fact_sales') }}),
     s as (select * from {{ ref('silver_pos_sales') }})

select 'fact_sales: not built yet (no rows)' as failed_check, count(*)::text as detail
from f having count(*) = 0

union all
select 'fact_sales: row count differs from silver.pos_sales (grain = one row per receipt line)',
       (select count(*) from f)::text || ' vs ' || (select count(*) from s)::text
where (select count(*) from f) <> (select count(*) from s)

union all
select 'fact_sales: total net_amount differs from silver.pos_sales',
       (select sum(net_amount) from f)::text || ' vs ' || (select sum(net_amount) from s)::text
where (select sum(net_amount) from f) is distinct from (select sum(net_amount) from s)

union all
select 'fact_sales: a foreign key is NULL (use the unknown member -1 instead)', count(*)::text
from f where sold_date_key is null or branch_key is null or product_key is null
          or customer_key is null or sale_type_key is null
having count(*) > 0

union all
select 'dim_customers: anonymous shoppers should map to the unknown member (-1)', count(*)::text
from f where customer_key = '-1' having count(*) = 0

union all
select 'dim_customers: Amina (C1001) must total 15,600 across her four receipts', coalesce(sum(f.net_amount), 0)::text
from f join {{ ref('dim_customers') }} c on c.customer_key = f.customer_key
where c.customer_id = 'C1001'
having coalesce(sum(f.net_amount), 0) <> 15600

union all
select 'dim_customers: no raw phone column allowed in Gold', string_agg(column_name, ', ')
from information_schema.columns
where table_schema = 'gold' and table_name in ('dim_customers', 'fact_sales')
  and column_name like '%phone%' and column_name <> 'phone_hash'
having count(*) > 0

