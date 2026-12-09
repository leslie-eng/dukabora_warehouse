{{ config(tags=['stage6', 'acceptance']) }}
{#
  THE question of the SCD lab (module Part 8.2):
      "How much did customers living in Nairobi County spend, versus customers in Mombasa County?"
  asked of Amina Wanjiru's four receipts (R-1 .. R-4, total KES 15,600) through each SCD type.
  One row per FAILED (type, view); empty = pass.  Expected values are the guide's own comparison table.
#}

with amina_sales as (
    select s.*
    from {{ ref('silver_pos_sales') }} s
    where s.phone_hash = (select max(phone_hash) from {{ ref('silver_crm_customers') }} where customer_id = 'C1001')
),

actual as (

    select 'Type 0' as scd_type, 'as stored' as view_name,
           sum(a.net_amount) filter (where d.county = 'Nairobi') as nairobi,
           sum(a.net_amount) filter (where d.county = 'Mombasa') as mombasa
    from amina_sales a join {{ ref('scd0_customers') }} d on d.phone_hash = a.phone_hash

    union all
    select 'Type 1', 'as stored',
           sum(a.net_amount) filter (where d.county = 'Nairobi'),
           sum(a.net_amount) filter (where d.county = 'Mombasa')
    from amina_sales a join {{ ref('scd1_customers') }} d on d.phone_hash = a.phone_hash

    union all
    select 'Type 2', 'as it was on the sale date',
           sum(a.net_amount) filter (where d.county = 'Nairobi'),
           sum(a.net_amount) filter (where d.county = 'Mombasa')
    from amina_sales a
    join {{ ref('scd2_customers') }} d
      on d.phone_hash = a.phone_hash and a.sold_date between d.effective_from and d.effective_to

    union all
    select 'Type 3', 'by current_county',
           sum(a.net_amount) filter (where d.current_county = 'Nairobi'),
           sum(a.net_amount) filter (where d.current_county = 'Mombasa')
    from amina_sales a join {{ ref('scd3_customers') }} d on d.phone_hash = a.phone_hash

    union all
    select 'Type 3', 'by previous_county',
           sum(a.net_amount) filter (where d.previous_county = 'Nairobi'),
           sum(a.net_amount) filter (where d.previous_county = 'Mombasa')
    from amina_sales a join {{ ref('scd3_customers') }} d on d.phone_hash = a.phone_hash

    union all
    select 'Type 4', 'current table only',
           sum(a.net_amount) filter (where d.county = 'Nairobi'),
           sum(a.net_amount) filter (where d.county = 'Mombasa')
    from amina_sales a join {{ ref('scd4_customers_current') }} d on d.phone_hash = a.phone_hash

    union all
    select 'Type 4', 'joined to the history table',
           sum(a.net_amount) filter (where h.county = 'Nairobi'),
           sum(a.net_amount) filter (where h.county = 'Mombasa')
    from amina_sales a
    join {{ ref('scd4_customers_current') }} d on d.phone_hash = a.phone_hash
    join {{ ref('scd4_customers_history') }} h
      on h.customer_id = d.customer_id and a.sold_date between h.effective_from and h.effective_to

    union all
    select 'Type 6', 'by historical_county',
           sum(a.net_amount) filter (where d.historical_county = 'Nairobi'),
           sum(a.net_amount) filter (where d.historical_county = 'Mombasa')
    from amina_sales a
    join {{ ref('scd6_customers') }} d
      on d.phone_hash = a.phone_hash and a.sold_date between d.effective_from and d.effective_to

    union all
    select 'Type 6', 'by current_county',
           sum(a.net_amount) filter (where d.current_county = 'Nairobi'),
           sum(a.net_amount) filter (where d.current_county = 'Mombasa')
    from amina_sales a
    join {{ ref('scd6_customers') }} d
      on d.phone_hash = a.phone_hash and a.sold_date between d.effective_from and d.effective_to
),

expected (scd_type, view_name, nairobi, mombasa) as (
    values
        ('Type 0', 'as stored',                    15600, 0),
        ('Type 1', 'as stored',                    0,     15600),
        ('Type 2', 'as it was on the sale date',   7700,  7900),
        ('Type 3', 'by current_county',            0,     15600),
        ('Type 3', 'by previous_county',           15600, 0),
        ('Type 4', 'current table only',           0,     15600),
        ('Type 4', 'joined to the history table',  7700,  7900),
        ('Type 6', 'by historical_county',         7700,  7900),
        ('Type 6', 'by current_county',            0,     15600)
)

select
    e.scd_type, e.view_name,
    e.nairobi as expected_nairobi, coalesce(a.nairobi, 0) as actual_nairobi,
    e.mombasa as expected_mombasa, coalesce(a.mombasa, 0) as actual_mombasa
from expected e
left join actual a on a.scd_type = e.scd_type and a.view_name = e.view_name
where a.scd_type is null
   or coalesce(a.nairobi, 0) <> e.nairobi
   or coalesce(a.mombasa, 0) <> e.mombasa
