{{ config(tags=['stage9', 'acceptance', 'governance']) }}
{#
  Acceptance test, stage 9: roles, least privilege and PII.  You create the roles with
  `make governance` (your script: warehouse/governance.sql).  One row per FAILED check; empty = pass.
#}

{# Run after every model has been built, otherwise the scan can race a table that dbt is replacing.
   (dbt cannot infer ref()s created in a loop, so the list is written out; add your own models here if you add any.) #}
-- depends_on: {{ ref('agg_monthly_revenue_independent') }}
-- depends_on: {{ ref('agg_monthly_sales_by_county') }}
-- depends_on: {{ ref('dim_branches') }}
-- depends_on: {{ ref('dim_customers') }}
-- depends_on: {{ ref('dim_customers_safe') }}
-- depends_on: {{ ref('dim_date') }}
-- depends_on: {{ ref('dim_products') }}
-- depends_on: {{ ref('dim_sale_types') }}
-- depends_on: {{ ref('edw_branches') }}
-- depends_on: {{ ref('edw_categories') }}
-- depends_on: {{ ref('edw_counties') }}
-- depends_on: {{ ref('edw_customer_county_history') }}
-- depends_on: {{ ref('edw_customers') }}
-- depends_on: {{ ref('edw_departments') }}
-- depends_on: {{ ref('edw_product_category_history') }}
-- depends_on: {{ ref('edw_products') }}
-- depends_on: {{ ref('edw_receipt_lines') }}
-- depends_on: {{ ref('edw_receipts') }}
-- depends_on: {{ ref('edw_vs_kimball_reconciliation') }}
-- depends_on: {{ ref('fact_inventory_daily') }}
-- depends_on: {{ ref('fact_order_lifecycle') }}
-- depends_on: {{ ref('fact_sales') }}
-- depends_on: {{ ref('fact_sales_as_was') }}
-- depends_on: {{ ref('fact_sales_incremental') }}
-- depends_on: {{ ref('obt_sales_enriched') }}
-- depends_on: {{ ref('quarantine_pos_sales') }}
-- depends_on: {{ ref('scd0_customers') }}
-- depends_on: {{ ref('scd1_customers') }}
-- depends_on: {{ ref('scd2_customers') }}
-- depends_on: {{ ref('scd2_products') }}
-- depends_on: {{ ref('scd3_customers') }}
-- depends_on: {{ ref('scd4_customers_current') }}
-- depends_on: {{ ref('scd4_customers_history') }}
-- depends_on: {{ ref('scd6_customers') }}
-- depends_on: {{ ref('silver_crm_customers') }}
-- depends_on: {{ ref('silver_ecom_order_lines') }}
-- depends_on: {{ ref('silver_ecom_orders') }}
-- depends_on: {{ ref('silver_erp_branches') }}
-- depends_on: {{ ref('silver_erp_products') }}
-- depends_on: {{ ref('silver_inv_stock_levels') }}
-- depends_on: {{ ref('silver_pos_sales') }}
-- depends_on: {{ ref('silver_pos_sales_parsed') }}

{# ---- PII leak scan, built at run time: every text column in the analytic schemas is searched for a Kenyan phone number ---- #}
{% set scan_sql %}
    select table_schema, table_name, column_name
    from information_schema.columns
    where table_schema in ('silver', 'gold', 'edw', 'mart_sales', 'mart_finance', 'quarantine', 'scd_lab')
      and data_type in ('text', 'character varying')
      and position('__dbt_' in table_name) = 0
    order by 1, 2, 3
{% endset %}
{% set leak_selects = [] %}
{% if execute %}
    {% set cols = run_query(scan_sql) %}
    {% for c in cols.rows %}
        {% do leak_selects.append(
            "select 'PII: a phone number appears in " ~ c[0] ~ "." ~ c[1] ~ "." ~ c[2] ~ "' as failed_check, count(*)::text as detail "
            ~ "from " ~ c[0] ~ "." ~ c[1] ~ " where regexp_replace(" ~ c[2] ~ ", '[ ()-]', '', 'g') ~ '(^|[^0-9a-zA-Z])(\\+?254|0)[17][0-9]{8}($|[^0-9a-zA-Z])' having count(*) > 0"
        ) %}
    {% endfor %}
{% endif %}

select 'role missing: ' || r as failed_check, 'create it in warehouse/governance.sql' as detail
from (values ('dukabora_analyst'), ('dukabora_engineer'), ('dukabora_finance')) v(r)
where not exists (select 1 from pg_roles where rolname = v.r)

union all
select 'analyst must be able to SELECT ' || t, 'GRANT SELECT ...'
from (values ('gold.fact_sales'), ('gold.dim_date'), ('gold.dim_branches'), ('gold.dim_products'),
             ('gold.dim_sale_types'), ('gold.dim_customers_safe')) v(t)
where exists (select 1 from pg_roles where rolname = 'dukabora_analyst')
  and not has_table_privilege('dukabora_analyst', v.t, 'select')

union all
select 'analyst must NOT be able to SELECT ' || t, 'personal data: revoke or never grant'
from (values ('gold.dim_customers'), ('silver.crm_customers'), ('silver.pos_sales'), ('bronze.crm_customers'),
             ('bronze.pos_sales'), ('quarantine.pos_sales')) v(t)
where exists (select 1 from pg_roles where rolname = 'dukabora_analyst')
  and has_table_privilege('dukabora_analyst', v.t, 'select')

union all
select 'finance must see sales facts but not customer dimension: ' || t, 'least privilege'
from (values ('gold.fact_sales', true), ('gold.dim_customers', false)) v(t, expected)
where exists (select 1 from pg_roles where rolname = 'dukabora_finance')
  and has_table_privilege('dukabora_finance', v.t, 'select') <> v.expected

union all
select 'engineer must be able to SELECT the Bronze and Silver layers', 'bronze.crm_customers / silver.crm_customers'
where exists (select 1 from pg_roles where rolname = 'dukabora_engineer')
  and not (has_table_privilege('dukabora_engineer', 'bronze.crm_customers', 'select')
       and has_table_privilege('dukabora_engineer', 'silver.crm_customers', 'select'))

union all
select 'dim_customers_safe: must not expose ' || column_name, 'data minimisation'
from information_schema.columns
where table_schema = 'gold' and table_name = 'dim_customers_safe'
  and column_name in ('full_name', 'phone_hash', 'customer_id', 'birth_date', 'phone_number')

union all
select 'dim_customers_safe: empty or missing', count(*)::text
from {{ ref('dim_customers_safe') }} having count(*) = 0

{% for q in leak_selects %}
union all
{{ q }}
{% endfor %}
