# Stage 11 -- Performance and physical design

**Time:** about 2 hours · **Module 06:** Part 2.4 (denormalisation), Part 7 (star schema performance), Part 11 and Appendix A (distribution, sort, columnar storage)
**You finish with:** a One Big Table beside the star, two query plans you can read, and an honest argument about what you cannot test on this engine.

## Concept

Performance is a trade, not a feature. A **star** keeps descriptions once (small, easy to correct) and pays with joins. A **One Big Table (OBT)**
flattens everything onto each fact row (fast scans, no joins) and pays in storage, in repeated text, and -- worst -- in
**correctness when a dimension changes**: the same fix must be made in millions of rows.

Cloud warehouses add physical choices that this engine does not have. On real Redshift: a **distribution key** decides which node each row
lives on (join two big tables on the same key and the join needs no network shuffle), a **sort key** orders rows on disk (so range filters skip blocks),
columns are compressed, and small dimensions are copied to every node (`DISTSTYLE ALL`). Floci's Redshift is plain PostgreSQL, so you can *reason* about those and cannot *measure* them.

## Worked example

Read a plan before you write one:

```bash
make sql Q="explain analyze select d.year_month, sum(f.net_amount) from gold.fact_sales f join gold.dim_date d on d.date_key = f.sold_date_key group by 1"
```
Find: the scan (`Seq Scan`), the join method (`Hash Join`), the row estimates against the actual rows, the total time. Which line took most of the time?

## Your turn

1. **Exercise:** `obt_sales_enriched` (columns are in the stub). Joins that cannot drop rows -- every key resolves thanks to the unknown members.
2. `make check STAGE=11`: the OBT must have exactly as many rows, and the same total, as `fact_sales`.
3. Compare, with numbers: table size (`select pg_size_pretty(pg_total_relation_size('gold.obt_sales_enriched'))`, then the star's tables), and `explain analyze` for "revenue by county by month" on both. Record what you saw.
4. Change a dimension: rename a branch in your Type 1 `dim_branches` and rebuild. How many rows of the star changed? How many rows of the OBT? What would that cost on a table of a billion rows?
5. On paper: choose `DISTKEY`, `SORTKEY` and `DISTSTYLE` for `fact_sales` and every dimension on real Redshift. Argue each choice in one sentence (journal 11.2).
6. Journal 11.1 - 11.3.

<details><summary>Hint 1 -- building the OBT</summary>

Start from `gold.fact_sales` and left-join each dimension; select the descriptive columns you want. After the join, `count(*)` must equal `fact_sales` -- if it is larger, a dimension has more than one row per key (a Type 2 dimension joined on the business key); if it is smaller, you used an inner join.
</details>
<details><summary>Hint 2 -- reading a plan</summary>

Read it inside-out and bottom-up: the most indented node runs first. "actual time" is per loop; multiply by "loops". "rows=1 ... actual rows=28253" means the planner had no statistics: `ANALYZE` the table and try again.
</details>
<details><summary>Hint 3 -- the Redshift choices (an argument, not an answer)</summary>

Big fact joined to a big dimension: distribute both on the join key. Small dimension: `ALL`. Sort the fact by the column you filter most (a date), compound or interleaved?
Consider: what if analysts mostly filter by branch instead? Write which assumption each of your choices rests on.
</details>

## Check yourself

`make check STAGE=11` verifies the OBT row count and total. The performance comparison and the Redshift argument are for your journal and your coach: the machine cannot grade them.

## Pitfalls

- Believing a timing on a 28,000-row table. Everything is fast at this size: look at the plan's *shape*, not its milliseconds.
- Flattening a Type 2 dimension by its current row and calling the OBT "as-was".
- Optimising before you have a slow query.

## Explain it back

Tell your coach when you would deliberately choose an OBT, and when you would refuse to.

## Stretch

Create a materialised view of revenue by county by month on the star. When is it refreshed? Who notices if it is stale? Compare with an `agg_` table built by dbt.
