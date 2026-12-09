# Stage 5 -- Kimball Gold

**Time:** about 3-4 hours · **Module 06:** Parts 2.4-2.5 (dimensional modelling), Part 6 (star schemas), Part 7 (facts and dimensions)
**You finish with:** a star schema -- `dim_date`, `dim_branches`, `dim_products`, `dim_customers`, `dim_sale_types`, `fact_sales` -- and a test showing Amina's spend.

## Concept

Dimensional modelling starts with four decisions, in this order: **business process**, **grain**, **dimensions**, **facts**.
The **grain** is one sentence saying what one row of the fact table is: here, *one POS line item*. Everything else follows:
a fact row holds numbers you can add (`qty`, `amount`) and keys that point to the descriptions (dimensions).
Two small ideas make stars robust: an **unknown member** (`-1`, so a missing customer is a row, not a NULL or a dropped sale)
and **degenerate dimensions** (`receipt_number` stays on the fact: it has no attributes of its own).

## Worked example

Done for you: `dim_date.sql` (the date spine, with its `-1` row) and `dim_branches.sql` (Type 1). Read them, then:

```bash
make dbt-run M="dim_date dim_branches"
make sql Q="select * from gold.dim_branches order by 1"
```
Notice the key: `{{ surrogate_key(['branch_code']) }}` -- an `md5` of the business key. The `-1` row is a union at the bottom.

## Your turn

1. Write the grain of `fact_sales` as a sentence at the top of the file (a comment).
2. **Exercise:** `dim_products` (Type 1 for now -- stage 6 makes it Type 2), `dim_sale_types` (a junk dimension of payment method, channel, `is_promotion`, `is_return`), `dim_customers` (Type 1 for now).
3. **Exercise:** `fact_sales`: one row per Silver POS line, keys to every dimension (anonymous and unknown customers get the `-1` member), `quantity`, `net_amount`, `sold_at`, and the degenerate `receipt_number` and `line_number` (column list in the stub).
4. `make check STAGE=5`. The checks include row-count reconciliation (Silver rows = fact rows), no orphan keys, and **Amina's total: 15,600**.
5. Complete the **bus matrix** in [docs/inmon-vs-kimball.md](../inmon-vs-kimball.md).
6. Journal 5.1 - 5.5.

<details><summary>Hint 1 -- the join</summary>

Silver stores the *business* keys; the fact needs the *surrogate* keys. Join Silver to each dimension on the business key and
`coalesce` the result to the `-1` key. Left joins only: an inner join would silently drop the sales you could not match.
</details>
<details><summary>Hint 2 -- the junk dimension</summary>

Take the distinct combinations of the four low-cardinality columns, key them with `surrogate_key([...])`. Start from the
fact's source, not from a hand-typed list -- an unexpected combination must not fall out of the model.
</details>
<details><summary>Hint 3 -- shape</summary>

```sql
select s.txn_id, s.receipt_number, s.line_number, d.date_key as sold_date_key, coalesce(b.branch_key, '-1') as branch_key, ...
from {{ ref('silver_pos_sales') }} s
left join {{ ref('dim_branches') }} b on b.branch_code = s.branch_code
```
</details>

## Check yourself

`make check STAGE=5`. If a test fails, `dbt build --store-failures` keeps the failing rows in an `audit` schema: query them.

## Pitfalls

- Joining facts to a dimension on a **natural key** and calling it a star: a changed dimension row then fans the facts out.
- Mixed grain (receipt and line in one table).
- NULL keys. A NULL never equals anything, so a NULL foreign key breaks every join and every test silently.
- Adding `loyalty_tier` to the fact "because it is handy". Facts are numbers and keys.

## Explain it back

Say the grain of `fact_sales` aloud, then say what happens to the revenue number if a colleague adds `product_category` to
the fact and one line is repeated per category. (Journal 5.1.)

## Stretch

Add `dim_time_of_day`, 24 rows. Which questions does it enable that `dim_date` cannot?
