{#
  Use the schema named in the model config exactly as written (bronze/silver/gold/quarantine ...),
  instead of dbt's default "<target schema>_<custom schema>".  The module's naming standard
  (Part 14.3) says the layer IS the schema.  Stage 10 revisits this: how would you keep dev and prod
  apart if both lived in one database?
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
