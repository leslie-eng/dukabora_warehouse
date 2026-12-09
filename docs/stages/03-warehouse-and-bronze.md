# Stage 3 -- Warehouse and Bronze

**Time:** about 3 hours · **Module 06:** Part 12.3 (Bronze rules), Part 14.4 (naming), Appendix B #5 (TRUNCATE-then-load)
**You finish with:** a warehouse cluster created by Terraform, Bronze tables loaded for the first week, and a loader you can safely run twice.

## Concept

**Bronze** keeps the source exactly as received: every column as TEXT (so a bad date never blocks a load), plus technical
`dwh_` columns saying *when*, *which batch* and *from which file*. No cleaning, no de-duplication, no business rules: all of
that is Silver's job, and Silver can only replay if Bronze is faithful.

A load must be **idempotent**: running the same batch twice leaves the same table as running it once. The naive fix is
`TRUNCATE` then load -- which throws away every *other* day too. The right unit of replacement is the **batch**.

## Worked example

Read `src/load/load_raw.py` top to bottom (it is short). Then run it *naively* and watch the problem:

```bash
make load DT=2026-01-01
make sql Q="select count(*) from bronze.pos_sales"
make load DT=2026-01-01
make sql Q="select count(*) from bronze.pos_sales"      # what happened?
```
(Stage 3 starts after the cluster exists: do your turn items 1-2 first.)

## Your turn

1. In `infra/warehouse.tf` create the warehouse cluster (the file lists the arguments). `make tf-plan`, read it, `make tf-apply`.
2. `make doctor` -- it should now list the cluster and reach the warehouse. If the cluster cannot be created against your Floci version, use plan B in [troubleshooting](../troubleshooting.md) and write down what failed.
3. Load the first week: `scripts/env.sh python scripts/run_range.py --from 2026-01-01 --to 2026-01-07 --what both`.
4. **Exercise: make the loader idempotent.** Re-running a batch must *replace* that batch: delete the rows with the same `dwh_batch_id` and insert again **in one transaction**.
5. **Exercise: audit every run.** Create `audit.load_log` (one row per batch: batch id, source, entity, rows loaded, status, started/finished at) and write to it from the loader.
6. **Exercise (from stage 2):** make the loader refuse a batch whose row count differs from its manifest.
7. Prove it: load the same day three times, then compare counts against the file.
8. Journal 3.1 - 3.3.

<details><summary>Hint 1 -- the transaction</summary>

psycopg opens a transaction for you; the connection's `with` block commits on success and rolls back on error. Put the
DELETE and the COPY inside the same block so a failed COPY cannot leave the batch deleted.
</details>
<details><summary>Hint 2 -- what "same batch" means</summary>

`dwh_batch_id` is derived from source and date (`pos_20260302_01`). Delete *by that value* -- never by date column
(the date columns are text in Bronze, and late rows would be missed).
</details>
<details><summary>Hint 3 -- shape of the answer</summary>

```python
with conn:                                   # one transaction
    cur.execute(f"DELETE FROM {table} WHERE dwh_batch_id = %s", (batch,))
    # ... COPY the rows ...
    cur.execute("INSERT INTO audit.load_log (...) VALUES (...)", (...))
```
Create `audit` and the table with `CREATE ... IF NOT EXISTS` at the start of the load.
</details>

## Check yourself

`make check STAGE=3` verifies the cluster, the Bronze tables, `audit.load_log`, and **that loading a batch twice does not change the row count**.
(It does this on a throwaway day, so your data is safe.)

## Pitfalls

- Casting in Bronze (`::date`, `::numeric`). One bad row will fail the whole load; keep TEXT.
- Forgetting that `COPY` text is untrusted: use parameters for values and an identifier regex for table names (the loader already does -- see why).
- Treating a TRUNCATE as "reset" in production. Appendix B #5 is a true story of a night of lost history.
- The Floci cluster is PostgreSQL: it has no `DISTKEY`, `SORTKEY` or `COPY FROM 's3://...'`. Journal 3.3 asks you to name what real Redshift would need.

## Explain it back

Tell your coach the difference between idempotent, atomic and exactly-once, and which one your loader now guarantees.

## Stretch

Make the loader load several days in parallel safely. What breaks, and what does the unique batch id protect?
