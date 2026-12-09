{{ config(tags=['stage7', 'acceptance']) }}
{#
  Acceptance test, stage 7 (Inmon): the normalised EDW and the data mart that sits on top of it.
  One row per FAILED check; empty = pass.
#}

{# --- lineage check, done at compile time from dbt's own graph: a DEPENDENT mart may only read from the EDW. --- #}
{% set lineage_violations = [] %}
{% for node in graph.nodes.values() %}
    {% if node.resource_type == 'model' and node.config.schema == 'mart_sales' and node.name == 'agg_monthly_sales_by_county' %}
        {% for dep in node.depends_on.nodes %}
            {% if not (dep.split('.')[-1].startswith('edw_') or dep.startswith('seed.')) %}
                {% do lineage_violations.append(node.name ~ ' reads ' ~ dep) %}
            {% endif %}
        {% endfor %}
    {% endif %}
{% endfor %}

with r  as (select * from {{ ref('edw_receipts') }}),
     rl as (select * from {{ ref('edw_receipt_lines') }}),
     m  as (select * from {{ ref('agg_monthly_sales_by_county') }}),
     cch as (select * from {{ ref('edw_customer_county_history') }})

select 'edw.receipts / receipt_lines: empty (not built yet?)' as failed_check, count(*)::text as detail
from rl having count(*) = 0

union all
select 'edw.receipt_lines: line count or total differs from silver_pos_sales',
       (select count(*) from rl)::text || ' / ' || coalesce((select sum(net_amount) from rl), 0)::text
where (select count(*) from rl) <> (select count(*) from {{ ref('silver_pos_sales') }})
   or coalesce((select sum(net_amount) from rl), 0) <> (select sum(net_amount) from {{ ref('silver_pos_sales') }})

union all
select 'edw.receipts: receipt_number must be unique (one row per receipt)', count(*)::text
from (select receipt_number from r group by 1 having count(*) > 1) x having count(*) > 0

union all
select 'edw.receipts: receipt count differs from the distinct receipts in silver_pos_sales',
       (select count(*) from r)::text
where (select count(*) from r) <> (select count(distinct receipt_number) from {{ ref('silver_pos_sales') }})

union all
select '3NF: receipt_lines repeats header facts (' || string_agg(column_name, ', ') || ')', count(*)::text
from information_schema.columns
where table_schema = 'edw' and table_name = 'receipt_lines'
  and column_name in ('branch_code', 'sold_at', 'payment_method', 'channel', 'customer_id', 'phone_hash')
having count(*) > 0

union all
select '3NF: region must live only in edw.counties, not on branch/customer tables', string_agg(table_name, ', ')
from information_schema.columns
where table_schema = 'edw' and column_name = 'region' and table_name <> 'counties'
having count(*) > 0

union all
select 'edw.customer_county_history: Amina must show Nairobi until 2026-03-14 then Mombasa from 2026-03-15', count(*)::text
from (
    select
        max(county) filter (where effective_to = date '2026-03-14')   as before_move,
        max(county) filter (where effective_from = date '2026-03-15') as after_move
    from cch where customer_id = 'C1001'
) a
where before_move is distinct from 'Nairobi' or after_move is distinct from 'Mombasa'
having count(*) > 0

union all
select 'Inmon answers the SCD question too: Amina as-was via EDW receipts must be 7,700 Nairobi / 7,900 Mombasa',
       coalesce(sum(l.net_amount) filter (where h.county = 'Nairobi'), 0)::text || ' / ' ||
       coalesce(sum(l.net_amount) filter (where h.county = 'Mombasa'), 0)::text
from rl l
join r using (receipt_number)
join cch h on h.customer_id = r.customer_id
          and (r.sold_at at time zone 'Africa/Nairobi')::date between h.effective_from and h.effective_to
where r.customer_id = 'C1001'
having coalesce(sum(l.net_amount) filter (where h.county = 'Nairobi'), 0) <> 7700
    or coalesce(sum(l.net_amount) filter (where h.county = 'Mombasa'), 0) <> 7900

union all
select 'mart_sales.agg_monthly_sales_by_county: empty or total differs from silver_pos_sales',
       coalesce((select sum(revenue) from m), 0)::text
where coalesce((select sum(revenue) from m), 0) <> (select sum(net_amount) from {{ ref('silver_pos_sales') }})

union all
select 'mart_sales.agg_monthly_sales_by_county: grain broken, duplicate (year_month, county)', count(*)::text
from (select year_month, county from m group by 1, 2 having count(*) > 1) x having count(*) > 0

{% for v in lineage_violations %}
union all
select 'LINEAGE: a dependent mart must read only from the EDW', '{{ v }}'
{% endfor %}
