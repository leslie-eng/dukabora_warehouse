{{ config(tags=['stage11', 'acceptance']) }}
{# Acceptance test, stage 11: the One Big Table must not lose, duplicate or change a rupee. #}

with o as (select * from {{ ref('obt_sales_enriched') }})

select 'obt_sales_enriched: empty (not built yet?)' as failed_check, count(*)::text as detail from o having count(*) = 0

union all
select 'obt_sales_enriched: row count differs from fact_sales (a join dropped or fanned out rows)',
       (select count(*) from o)::text || ' vs ' || (select count(*) from {{ ref('fact_sales') }})::text
where (select count(*) from o) <> (select count(*) from {{ ref('fact_sales') }})

union all
select 'obt_sales_enriched: total net_amount differs from fact_sales',
       coalesce((select sum(net_amount) from o), 0)::text
where coalesce((select sum(net_amount) from o), 0) <> (select sum(net_amount) from {{ ref('fact_sales') }})

