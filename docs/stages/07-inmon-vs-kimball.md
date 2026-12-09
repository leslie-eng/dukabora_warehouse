# Stage 7 -- Inmon vs Kimball

**Time:** about 4 hours · **Module 06:** Parts 2.4, 2.7 (Inmon, Kimball, hybrid), Part 5 (normalisation), Part 12 (Medallion), Part 14 (naming)
**You finish with:** a normalised enterprise warehouse, a dependent mart, an independent mart, and a reconciliation of all three approaches to the same question.

## Concept

Same data, two philosophies. **Inmon:** model the whole enterprise once, in third normal form (3NF) -- one version of the truth;
analysts query *dependent* marts derived from it. **Kimball:** build conformed stars one business process at a time and let those stars
*be* the warehouse. The danger in both is the **independent mart**: a department builds its own from source, re-implements the rules, and
produces a different number. [docs/inmon-vs-kimball.md](../inmon-vs-kimball.md) has the comparison table and the bus matrix.

Everything you built in stages 4-6 is already a hybrid (Silver integrates; Gold publishes stars). This stage builds the Inmon side so you
can compare them with your own hands.

## Worked example

Done: `edw_counties`, `edw_branches`, `edw_departments`, `edw_categories`, `edw_products` (3NF: each fact stored once, linked by keys),
and the anti-pattern `agg_monthly_revenue_independent` (reads Bronze directly). Read the five EDW models in order -- notice that
counties are their own table and products reference categories, which reference departments.

```bash
make dbt-run M="edw_counties edw_branches edw_departments edw_categories edw_products"
make sql Q="select * from edw.categories order by 1 limit 10"
```
(In the database the `edw_` prefix is dropped by an `alias`: `edw.products`.)

## Your turn

1. **Exercise:** `edw_product_category_history` (the Inmon way of keeping history: a separate table with effective dates), `edw_customers`, `edw_customer_county_history`, `edw_receipts`, `edw_receipt_lines` (header and lines, as 3NF demands).
2. **Exercise:** `agg_monthly_sales_by_county` -- a **dependent mart**: it may read only `edw` tables. A compile-time test checks the lineage with dbt's own graph; try to cheat and read what happens.
3. **Exercise:** `edw_vs_kimball_reconciliation`: month by month, revenue from the EDW mart, from the Kimball star, and from the independent mart side by side with differences.
4. Run `make check STAGE=7`. The Kimball and the Inmon totals must agree to the cent -- two models of the same truth.
5. **The investigation.** The independent mart is wrong by KES 186,520.60. Decompose the gap into its causes using only SQL. (Tiered hints in [inmon-vs-kimball.md](../inmon-vs-kimball.md).)
6. Draw where the Medallion layers sit relative to Inmon and Kimball (journal 7.3). Journal 7.1 - 7.4.

<details><summary>Hint 1 -- the EDW history table</summary>

An EDW is normalised, so history cannot live inside the entity row: `edw_product_category_history(sku, category_id, valid_from, valid_to)`
is the 3NF counterpart of a Type 2 dimension. Notice that you are building the *same idea* twice.
</details>
<details><summary>Hint 2 -- receipt header vs lines</summary>

A receipt has a branch, a date and a customer **once**; each line has a SKU, quantity and amount. Splitting them removes the redundancy the star deliberately keeps.
Check: `count(distinct receipt_number)` in the header = headers in the lines.
</details>
<details><summary>Hint 3 -- the gap</summary>

Three steps that Silver does and the independent mart skips. Size each separately on Bronze. Their sum is the gap; if yours does not close, one of them is measured differently from mine.
</details>

## Check yourself

`make check STAGE=7`. The test also fails if your dependent mart reads anything outside `edw`.

## Pitfalls

- Making the EDW a copy of Silver. The point is *integration* and normalisation: one `customers`, one `products`, not one per source.
- Reading Silver from the "dependent" mart "just this once".
- Declaring a winner. Both are tools; the journal asks you to choose *for Duka Bora* and to say what would change the choice.

## Explain it back

Pretend your coach is the finance director: explain in plain language why the number on the independent mart is not the number to trust,
without using the words "grain", "Silver" or "dedupe".

## Stretch

Sketch a Data Vault (hubs, links, satellites) for the same data. Where would it differ from your EDW? When would it earn its complexity?
