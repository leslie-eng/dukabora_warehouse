# Stage 4 -- Silver with dbt

**Time:** about 3 hours · **Module 06:** Part 12 (Medallion; Silver rules and the six-row walkthrough), Part 14.2 (naming), Part 15 (PII)
**You finish with:** Silver tables for CRM and inventory, a quarantine that explains every rejected POS row, and a reconciliation test that passes.

## Concept

**Silver** is where the data becomes trustworthy: typed, standardised, de-duplicated -- and where bad rows are **quarantined with
a reason, never silently dropped**. You can only prove a number if every Bronze row is accounted for:

> Bronze = Silver + quarantined + duplicates removed

dbt turns each of those steps into a SQL `select` in version control, with tests next to it.

## Before you start

Stage 3 loaded one week. Load the whole period now (a few minutes): `make ingest FROM=2026-01-01 TO=2026-04-30`. All the check figures below assume it.

## Worked example

These models are done for you; read them in this order and run them:

```bash
make dbt-seed
make dbt-run M="silver_erp_branches silver_erp_products silver_pos_sales_parsed"
make dbt-test M=silver_pos_sales
```
- `silver_pos_sales_parsed.sql` -- how vendor-2 dates (day first) and `KES 1,150.00` amounts are parsed, how duplicates are removed, and how `failed_rules` records *every* reason a row fails.
- `silver_pos_sales.sql` and `quarantine_pos_sales.sql` -- the two halves of the split.
- `_silver_unit_tests.yml` -- the six-row walkthrough from module Part 12, run as a dbt **unit test** (no database rows needed).

Then open `data/extracts/_faults_answer_key.json` **only after** you have looked at the quarantine yourself.

## Your turn

1. `make dbt-run M=quarantine_pos_sales` and group by `failed_rules`. Which planted faults did the rules catch? Which one is not a rule at all (and why)?
2. **Exercise:** implement `silver_crm_customers` (stub: typed, empty). Standardise text (trim, `initcap` names, lower-case counties), parse dates, hash the phone with `phone_hash` -- and **keep daily snapshots** (grain: customer x snapshot date).
3. **Exercise:** implement `silver_inv_stock_levels`.
4. Run `make check STAGE=4`. It tells you which checks fail and gives the first failing row.
5. Look at 17 Feb in the CRM. Why would an upper-case day hurt stage 6 if you had not standardised?
6. Journal 4.1 - 4.3.

<details><summary>Hint 1 -- phone numbers</summary>

`to_e164` and `phone_hash` are in `macros/helpers.sql`. Look at how `silver_pos_sales_parsed` uses them, then do the same for the CRM.
Raw phone numbers must not leave Bronze.
</details>
<details><summary>Hint 2 -- snapshots</summary>

Bronze already has one row per customer per `dwh_load_date`. Do not collapse to "latest" -- stage 6 needs the history.
</details>
<details><summary>Hint 3 -- check figures</summary>

POS: 28,386 Bronze rows = 28,253 Silver + 13 quarantined + 120 duplicates. CRM: 330 customers. Inventory: 185 rows per day.
Your own numbers should match; if they do not, find out *why* before moving on.
</details>

## Check yourself

`make check STAGE=4` (it runs `dbt build --select +tag:stage4`).

## Pitfalls

- Dropping bad rows to make a test pass. Quarantine them with the reason.
- De-duplicating on the wrong key (a receipt has many lines: `txn_id` is the line).
- Standardising *after* change detection -- fake history (Appendix B #2).
- Hashing without a salt. Hashing with the salt in git.

## Explain it back

Why does Silver keep the quarantine instead of fixing the rows? Who should own the quarantine table? (Journal 4.1.)

## Stretch

Add a dbt `source freshness` check to the CRM source and make it fail on a stale extract.
