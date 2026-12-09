# Stage 10 -- Pipelines and environments

**Time:** about 3 hours · **Module 06:** Part 11 (ETL vs ELT), Part 12 (late-arriving data), Appendix B (reloads)
**You finish with:** an incremental fact proven equal to a full rebuild, a `prod` environment described in Terraform variables, and a CI workflow that runs the checks.

## Concept

A full rebuild is simple and correct and gets slower every day. An **incremental** model processes only what is new. The risk is that it
quietly drifts from the truth, so the only acceptable incremental model is one you can **prove equals the full rebuild** -- and that
survives being run twice (**idempotent**). The key design decision: filter on when the row *arrived* (`dwh_load_date`), not when the
sale *happened* (`sold_at`), because a till that was offline sends Monday's sales on Thursday.

## Worked example

Try the idea on paper first: it is Thursday and today's POS file contains 40 lines sold on Monday. A model that asks
"give me everything with `sold_at` after the latest `sold_at` I have" loads them. Does it? (No -- Monday is not after Wednesday.) Write
what it loses, then read dbt's [incremental models](https://docs.getdbt.com/docs/build/incremental-models) page for `is_incremental()`.

## Your turn

1. **Set the stage.** `make reset-bronze`, then `make ingest FROM=2026-01-01 TO=2026-04-23`, then `make dbt-build`.
2. **Exercise:** `fact_sales_incremental` -- `materialized='incremental'`, `unique_key='txn_id'`, filtering on `dwh_load_date`. Pick a strategy (delete+insert is fine on this engine) and write down *why*.
3. Load the last week: `make ingest FROM=2026-04-24 TO=2026-04-30`. Rebuild the Silver and Gold models (full) **and** the incremental model (incrementally -- do **not** use `--full-refresh`).
4. `make check STAGE=10`. The incremental fact must be identical to `fact_sales`; run `make dbt-run M=fact_sales_incremental` three more times and check again (idempotency).
5. **Environments (design + Terraform).** `infra/variables.tf` already has `environment` (`dev` | `prod`). Describe in your journal -- and then in code, for `prod` -- what differs: bucket names, state key, destroy protection, the password source. You do **not** need to apply `prod` to Floci; reading the `terraform plan` for it is the exercise (`terraform plan -var environment=prod` with a different state key).
6. Copy `ci/github-actions.example.yml` to `.github/workflows/ci.yml` in your own repository and read every step. Which steps need secrets? Which are safe on a pull request from a fork?
7. Journal 10.1 - 10.3.

<details><summary>Hint 1 -- the incremental filter</summary>

```sql
{% if is_incremental() %}
where dwh_load_date > (select max(dwh_load_date) from {{ this }})
{% endif %}
```
Does `>` or `>=` survive a run that failed halfway through a day? What does `unique_key` do for you in that case?
</details>
<details><summary>Hint 2 -- the late line</summary>

The late sale keeps its old `sold_at` but gets a new `dwh_load_date`: so the filter picks it up, and the join to `dim_date` (on `sold_at`) still puts it in the right
month. Prove it: find a line whose `sold_at` is days before its `dwh_load_date`.
</details>
<details><summary>Hint 3 -- a dimension changed under a fact</summary>

The incremental fact picks up *new rows*. If a dimension row changes (Amina's county), old facts are not touched. Is that right for a Type 2 dimension? For a Type 1? Which of your tables would need a full refresh, and how would you know?
</details>

## Check yourself

`make check STAGE=10` verifies the model is incremental with `unique_key=txn_id`, no duplicated keys, and the same rows, keys and measures as the full `fact_sales`.

## Pitfalls

- Filtering on the business timestamp and silently losing late data.
- `--full-refresh` as a habit: it hides drift instead of proving there is none.
- A second run that appends (no `unique_key`).
- Different environments sharing one state file or one bucket: `terraform destroy` in dev then removes prod.
- Secrets in the CI file. Use the CI system's secret store, never the YAML.

## Explain it back

Define "idempotent" in one sentence, then explain how you *demonstrated* it rather than assumed it.

## Stretch

Add a dbt `freshness` threshold that errors (not just warns) when the POS source is more than 36 hours old, and run `dbt source freshness` in CI.
