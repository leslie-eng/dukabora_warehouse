{{ config(alias='dim_date', tags=['stage5']) }}

{#
  WORKED EXAMPLE (stage 5).  A date dimension is generated, not extracted from a source system
  (module Part 14.7: "date_key is a YYYYMMDD integer so it sorts and filters without a join").
  Grain: one row per calendar day of 2026, plus the unknown member date_key = -1.

  generate_series() is a PostgreSQL function; real Redshift only allows it on the leader node, so
  production Redshift projects usually build the spine from a seed or a recursive CTE instead.
#}

with spine as (
    select d::date as full_date
    from generate_series('2026-01-01'::date, '2026-12-31'::date, interval '1 day') as g(d)
),

holidays as (
    select month_day, holiday_name from {{ ref('ref_fixed_date_holidays') }}
)

select
    to_char(s.full_date, 'YYYYMMDD')::integer           as date_key,
    s.full_date,
    extract(isodow from s.full_date)::integer           as day_of_week,       -- 1 = Monday
    trim(to_char(s.full_date, 'Day'))                   as day_name,
    extract(week from s.full_date)::integer             as iso_week,
    extract(month from s.full_date)::integer            as month_number,
    trim(to_char(s.full_date, 'Month'))                 as month_name,
    to_char(s.full_date, 'YYYY-MM')                     as year_month,
    extract(quarter from s.full_date)::integer          as quarter_number,
    extract(year from s.full_date)::integer             as year_number,
    (extract(isodow from s.full_date) in (6, 7))        as is_weekend,
    (h.holiday_name is not null)                        as is_public_holiday,
    h.holiday_name
from spine s
left join holidays h on h.month_day = to_char(s.full_date, 'MM-DD')

union all

-- Unknown member: facts whose date cannot be resolved point here instead of carrying a NULL key.
select -1, null, null, 'Unknown', null, null, 'Unknown', 'Unknown', null, null, null, null, null
