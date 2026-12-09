{{ config(tags=['stage8', 'acceptance']) }}
{#
  Acceptance test, stage 8: a periodic snapshot (inventory) and an accumulating snapshot (order lifecycle).
  One row per FAILED check; empty = pass.
#}

with o   as (select * from {{ ref('silver_ecom_orders') }}),
     ol  as (select * from {{ ref('silver_ecom_order_lines') }}),
     inv as (select * from {{ ref('fact_inventory_daily') }}),
     lc  as (select * from {{ ref('fact_order_lifecycle') }})

select 'silver_ecom_orders: empty (not built yet?)' as failed_check, count(*)::text as detail
from o having count(*) = 0

union all
select 'silver_ecom_orders: grain broken (order_id, status)', count(*)::text
from (select order_id, status from o group by 1, 2 having count(*) > 1) x having count(*) > 0

union all
select 'silver_ecom_order_lines: grain broken (order_id, line_number) or empty', count(*)::text
from (select order_id, line_number from ol group by 1, 2 having count(*) > 1) x
having count(*) > 0 or (select count(*) from ol) = 0

union all
select 'fact_inventory_daily: row count differs from silver_inv_stock_levels',
       (select count(*) from inv)::text || ' vs ' || (select count(*) from {{ ref('silver_inv_stock_levels') }})::text
where (select count(*) from inv) <> (select count(*) from {{ ref('silver_inv_stock_levels') }})

union all
select 'fact_inventory_daily: stock_value must equal qty_on_hand * unit_cost', count(*)::text
from inv where stock_value <> qty_on_hand * unit_cost having count(*) > 0

union all
select 'fact_inventory_daily: one day must hold exactly 185 branch x sku rows (5 x 37)', count(*)::text
from (select snapshot_date_key from inv group by 1 having count(*) <> 185) x having count(*) > 0

union all
select 'fact_order_lifecycle: must have one row per order (1,384 expected)', count(*)::text
from lc having count(*) <> 1384 or count(distinct order_id) <> count(*)

union all
select 'fact_order_lifecycle: current_status mix differs from the latest status of each order',
       string_agg(current_status || '=' || n::text, ', ' order by current_status)
from (select current_status, count(*) n from lc group by 1) x
having string_agg(current_status || '=' || n::text, ', ' order by current_status)
    is distinct from 'delivered=1323, dispatched=25, paid=25, placed=11'

union all
select 'fact_order_lifecycle: delivered orders need all four date keys and non-negative durations', count(*)::text
from lc
where current_status = 'delivered'
  and (paid_date_key = -1 or dispatched_date_key = -1 or delivered_date_key = -1
       or hours_placed_to_paid < 0 or hours_paid_to_dispatched < 0 or hours_dispatched_to_delivered < 0
       or hours_dispatched_to_delivered is null)
having count(*) > 0

union all
select 'fact_order_lifecycle: milestones not reached must be date key -1 with NULL durations', count(*)::text
from lc
where (current_status = 'placed'     and (paid_date_key <> -1 or hours_placed_to_paid is not null))
   or (current_status = 'paid'       and (dispatched_date_key <> -1 or hours_paid_to_dispatched is not null))
   or (current_status = 'dispatched' and (delivered_date_key <> -1 or hours_dispatched_to_delivered is not null))
having count(*) > 0

union all
select 'fact_order_lifecycle: order_value differs from the sum of silver_ecom_order_lines',
       coalesce(sum(order_value), 0)::text || ' vs ' || (select coalesce(sum(net_amount), 0) from ol)::text
from lc having coalesce(sum(order_value), 0) <> (select coalesce(sum(net_amount), 0) from ol)
