{{ config(alias='counties', tags=['stage7']) }}

{#
  WORKED EXAMPLE (stage 7, Inmon).  The enterprise data warehouse is normalised (3NF): every fact is stored
  once, in the table about that thing.  'Which region is a county in?' is a fact about the COUNTY, so it lives
  here -- not repeated on every branch and every customer (that would be a transitive dependency).
  Contrast with gold.dim_branches, where region is deliberately repeated on each row for fast, simple queries.
#}

select county, region
from {{ ref('ref_county_region') }}
