{#
  WORKED EXAMPLE of the reconciliation rule in module Part 12.6:

      Bronze rows  =  Silver rows  +  quarantined rows  +  duplicates removed

  Every pipeline should be able to prove its counts like this.  The test returns a row (= fails) when the
  equation does not hold.
#}

with bronze as (
    select count(*) as n, count(distinct txn_id) as distinct_txn from {{ source('bronze', 'pos_sales') }}
),
silver as (select count(*) as n from {{ ref('silver_pos_sales') }}),
quarantined as (select count(*) as n from {{ ref('quarantine_pos_sales') }})

select
    bronze.n                         as bronze_rows,
    silver.n                         as silver_rows,
    quarantined.n                    as quarantined_rows,
    bronze.n - bronze.distinct_txn   as duplicates_removed
from bronze, silver, quarantined
where bronze.n <> silver.n + quarantined.n + (bronze.n - bronze.distinct_txn)
