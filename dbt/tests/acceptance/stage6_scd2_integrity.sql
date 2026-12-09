{{ config(tags=['stage6', 'acceptance']) }}
{#
  A Type 2 dimension is only trustworthy if its versions tile the timeline: no gaps, no overlaps, exactly
  one current row.  One row per FAILED check; empty = pass.
#}

with c as (select * from {{ ref('scd2_customers') }}),
     c6 as (select * from {{ ref('scd6_customers') }}),
     ordered as (
         select customer_id, effective_from, effective_to,
                lead(effective_from) over (partition by customer_id order by effective_from) as next_from
         from c
     )

select 'scd2_customers: empty (not built yet?)' as failed_check, count(*)::text as detail
from c having count(*) = 0

union all
select 'scd2_customers: customer_key is not unique', count(*)::text
from (select customer_key from c group by 1 having count(*) > 1) x having count(*) > 0

union all
select 'scd2_customers: not exactly one current row per customer', count(*)::text
from (select customer_id from c group by 1 having count(*) filter (where is_current) <> 1) x having count(*) > 0

union all
select 'scd2_customers: gap or overlap between consecutive versions', count(*)::text
from ordered where next_from is not null and effective_to + 1 <> next_from having count(*) > 0

union all
select 'scd2_customers: current version must end on 9999-12-31', count(*)::text
from c where is_current and effective_to <> date '9999-12-31' having count(*) > 0

union all
select 'scd2_customers: one-day versions on the upper-case CRM day (17 Feb) -- standardise text in Silver first', count(*)::text
from c where effective_from = date '2026-02-17' and effective_to = date '2026-02-17' having count(*) > 0

union all
select 'scd2_customers: customer count differs from the CRM (330 expected)', count(distinct customer_id)::text
from c having count(distinct customer_id) <> (select count(distinct customer_id) from {{ ref('silver_crm_customers') }})

union all
select 'scd2_customers: Amina (C1001) must have exactly two versions, the second starting 2026-03-15', count(*)::text
from (
    select count(*) as n, max(effective_from) as last_from
    from c where customer_id = 'C1001'
) a where n <> 2 or last_from <> date '2026-03-15' having count(*) > 0

union all
select 'scd2_customers: Brian (C1002) name fix is Type 1 -- every version must show the corrected name', count(*)::text
from c where customer_id = 'C1002' and full_name <> 'Brian Otieno' having count(*) > 0

union all
select 'scd2_customers: loyalty_tier is tracked, so some customer must have more than one version of the same county', count(*)::text
from (select 1 where not exists (
    select 1 from c group by customer_id, county having count(*) > 1
)) x having count(*) > 0

union all
select 'scd6_customers: current_county must be identical on every version of a customer', count(*)::text
from (select customer_id from c6 group by 1 having count(distinct current_county) > 1) x having count(*) > 0

union all
select 'scd6_customers: Amina must have two versions (Nairobi then Mombasa)', count(*)::text
from (select count(*) as n from c6 where customer_id = 'C1001') a where n <> 2 having count(*) > 0
