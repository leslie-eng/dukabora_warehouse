{{ config(tags=['stage7', 'acceptance']) }}
{#
  The punchline of stage 7: Kimball and Inmon, built independently from the same Silver data, must agree to
  the cent -- and the independent mart must NOT.  One row per FAILED check; empty = pass.
#}

with rec as (select * from {{ ref('edw_vs_kimball_reconciliation') }})

select 'reconciliation: empty (not built yet?)' as failed_check, count(*)::text as detail
from rec having count(*) = 0

union all
select 'reconciliation: expected 4 months (2026-01 .. 2026-04)', count(*)::text
from rec having count(*) <> 4

union all
select 'reconciliation: EDW and Kimball disagree in ' || year_month, edw_minus_kimball::text
from rec where edw_minus_kimball is distinct from 0

union all
select 'reconciliation: Kimball total differs from silver_pos_sales', sum(kimball_revenue)::text
from rec having sum(kimball_revenue) is distinct from (select sum(net_amount) from {{ ref('silver_pos_sales') }})

union all
select 'reconciliation: the independent mart was expected to DISAGREE somewhere (it skips Silver''s rules) -- is it joined in?',
       count(*)::text
from rec where coalesce(independent_minus_kimball, 0) <> 0 having count(*) = 0
