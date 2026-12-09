{# ---------------------------------------------------------------------------------------------
   Small helpers used across the layers. Read them: each one encodes a rule from the module.
   --------------------------------------------------------------------------------------------- #}

{# Warehouse surrogate key: deterministic, assigned from the business key, never renumbered.
   (Module Part 14.7 / Appendix B #3: ROW_NUMBER() rebuilds shift every key when a new row arrives.
   A hash of the business key -- plus effective_from for SCD2 -- is stable across full refreshes.) #}
{% macro surrogate_key(exprs) -%}
    md5(concat_ws('|'
    {%- for e in exprs -%}
        , coalesce(cast({{ e }} as text), '_null_')
    {%- endfor -%}
    ))
{%- endmacro %}


{# '0712 345 678' / '+254712345678' / '254712345678' -> '+254712345678', else NULL (Part 12.4). #}
{% macro to_e164(col) -%}
    (case
        when regexp_replace(coalesce({{ col }}, ''), '[^0-9]', '', 'g') ~ '^0[17][0-9]{8}$'
            then '+254' || substr(regexp_replace({{ col }}, '[^0-9]', '', 'g'), 2)
        when regexp_replace(coalesce({{ col }}, ''), '[^0-9]', '', 'g') ~ '^254[17][0-9]{8}$'
            then '+' || regexp_replace({{ col }}, '[^0-9]', '', 'g')
    end)
{%- endmacro %}


{# Pseudonymise a phone number: salted SHA-256 of the E.164 form. Pseudonymised data is STILL personal
   data (Part 15.5). LAB SHORTCUT: the salt is read from PII_SALT and therefore appears in
   dbt/target/*.sql and dbt/logs -- both git-ignored. Stage 9 asks you to move hashing into a database
   function so the salt never leaves the platform. #}
{% macro phone_hash(col) -%}
    (case when {{ to_e164(col) }} is not null
        then encode(sha256(convert_to('{{ env_var("PII_SALT") }}' || {{ to_e164(col) }}, 'UTF8')), 'hex')
    end)
{%- endmacro %}


{# The ingest date encoded in a batch id: pos_20260302_01 -> 2026-03-02. #}
{% macro batch_date(col) -%}
    to_date(substr({{ col }}, position('_' in {{ col }}) + 1, 8), 'YYYYMMDD')
{%- endmacro %}
