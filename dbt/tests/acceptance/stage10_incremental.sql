{{ config(tags=['stage10', 'acceptance']) }}
{#
  Acceptance test, stage 10: the incremental fact must be configured incrementally AND be indistinguishable from
  the full-rebuild fact -- after any number of runs.  One row per FAILED check; empty = pass.
#}

{% set mat = [] %}
{% for node in graph.nodes.values() %}
    {% if node.resource_type == 'model' and node.name == 'fact_sales_incremental' %}
        {% do mat.append(node.config.materialized ~ '|' ~ (node.config.unique_key | string)) %}
    {% endif %}
{% endfor %}

with i as (select * from {{ ref('fact_sales_incremental') }}),
     f as (select * from {{ ref('fact_sales') }})

select 'fact_sales_incremental: must be materialized=incremental with unique_key=txn_id (found: {{ mat | join(',') }})' as failed_check,
       '' as detail
{% if mat | length == 0 or not mat[0].startswith('incremental|txn_id') %}
{% else %}
where false
{% endif %}

union all
select 'fact_sales_incremental: row count differs from fact_sales', (select count(*) from i)::text || ' vs ' || (select count(*) from f)::text
where (select count(*) from i) <> (select count(*) from f)

union all
select 'fact_sales_incremental: txn_id duplicated (re-running added rows)', count(*)::text
from (select txn_id from i group by 1 having count(*) > 1) x having count(*) > 0

union all
select 'fact_sales_incremental: measures or keys differ from fact_sales', count(*)::text
from i join f using (txn_id)
where i.net_amount <> f.net_amount or i.quantity <> f.quantity or i.customer_key <> f.customer_key
   or i.product_key <> f.product_key or i.branch_key <> f.branch_key
having count(*) > 0
