{{ config(alias='agg_monthly_revenue_independent', schema='mart_finance', tags=['stage7']) }}

{#
  WORKED EXAMPLE OF AN ANTI-PATTERN (stage 7): the INDEPENDENT DATA MART.
  The Finance team built its own revenue number straight from the raw POS extract, with its own rules:
  it works, it is quick, and it quietly disagrees with everyone else.  Read it, then ask:
    1. Which of Silver's rules did Finance not apply?   2. How big is each gap?   3. Whose number is right?
  (Module Part 6: independent marts give "inconsistent results" because each team re-implements the logic.)
#}

select
    case when sold_at ~ '^\d{4}-' then substr(sold_at, 1, 7)
         else substr(sold_at, 7, 4) || '-' || substr(sold_at, 4, 2)
    end                                                          as year_month,
    sum(regexp_replace(amount, '[^0-9.]', '', 'g')::numeric)     as revenue,
    count(*)                                                     as lines
from {{ source('bronze', 'pos_sales') }}
group by 1
