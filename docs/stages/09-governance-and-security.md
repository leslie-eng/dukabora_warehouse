# Stage 9 -- Governance and security

**Time:** about 2 hours · **Module 06:** Part 15 (governance, privacy, Kenya Data Protection Act 2019), Part 12 (pseudonymise early)
**You finish with:** three roles with least-privilege grants, an analyst-safe customer view, and a scan that proves no phone number leaked into Gold.

## Concept

Governance is *who may see what, and why*. Three habits do most of the work: **least privilege** (a role gets the minimum it needs),
**data minimisation** (do not carry personal data further than the layer that needs it), and **pseudonymisation** (replace
identifiers with a salted hash early). Note the vocabulary: a salted hash is pseudonymised, **not anonymised** -- under the Kenya Data
Protection Act 2019 it is still personal data if the person can be re-identified, so it still needs a lawful basis and protection.

## Worked example

Look at what you have already done: Silver hashes the phone number; Gold has no raw phone column (an acceptance test in stage 5 forbids it).
Run the scan to see the idea:

```bash
make dbt-test M=tag:governance
```
It reads every column of every Gold table and looks for something that looks like a Kenyan phone number. Reading
`dbt/tests/acceptance/stage9_governance.sql` is worth the ten minutes: it is a data-quality test for *privacy*.

## Your turn

1. In `warehouse/governance.sql` create `dukabora_analyst`, `dukabora_finance` and `dukabora_engineer` (see the file's comments for what each may read). Make the script **safe to run twice**.
2. **Exercise:** `dim_customers_safe` (a view over `dim_customers` without personal columns -- the analyst's window onto customers).
3. Run it in this order: `make dbt-build` -> `make governance` -> `make check STAGE=9`. The order matters (see below).
4. Try to read Bronze and `gold.dim_customers` as `dukabora_analyst` (`SET ROLE`). What error do you get?
5. Journal 9.1 - 9.3.

<details><summary>Hint 1 -- idempotent role creation</summary>

PostgreSQL has no `CREATE ROLE IF NOT EXISTS`. Use a `DO $$ ... IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '...') THEN CREATE ROLE ... END IF; $$` block.
</details>
<details><summary>Hint 2 -- schema access is a separate grant</summary>

`GRANT SELECT ON TABLE` is not enough: the role also needs `USAGE` on the **schema**. A "permission denied for schema" error means this one.
</details>
<details><summary>Hint 3 -- shape</summary>

```sql
GRANT USAGE ON SCHEMA gold TO dukabora_analyst;
GRANT SELECT ON gold.fact_sales, gold.dim_date, gold.dim_branches, gold.dim_products, gold.dim_sale_types, gold.dim_customers_safe TO dukabora_analyst;
```
Leave `gold.dim_customers` out. What other schemas must the analyst never touch?
</details>

## Check yourself

`make check STAGE=9` builds, applies your SQL, then runs the governance tests. It checks the roles exist, the analyst can read what it should and nothing it shouldn't, finance cannot see customers, engineers can reach Bronze/Silver, the safe view exposes no personal column, and no phone number appears anywhere in Gold.

## Pitfalls

- **Grants vanish when dbt rebuilds a table** -- dbt drops and recreates it, and the grants go with it. That is why the order is build -> governance -> test. The permanent fix is dbt's `grants` config (or a post-hook); try it as a stretch, and answer journal 9.3.
- Granting to `PUBLIC`. Everyone is in `PUBLIC`.
- Calling a hash "anonymised".
- Putting the salt in the repository. It is configuration (`PII_SALT`), kept outside git, rotated with a plan.

## Explain it back

Pretend a student asks "we hash the phone numbers, so we're GDPR/DPA-safe, right?" What do you tell them?

## Stretch

Replace the safe view with column-level grants, then with dynamic data masking (not in this PostgreSQL; describe how Redshift does it). Add a retention rule: Bronze personal data is deleted after N days -- what breaks downstream?
