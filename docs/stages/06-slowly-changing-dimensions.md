# Stage 6 -- Slowly changing dimensions

**Time:** about 4 hours · **Module 06:** Part 8 (SCD types; Amina 7,700 / 7,900 / 15,600), Part 12 (standardise before you compare)
**You finish with:** SCD Types 0, 1, 2, 3, 4 and 6 for the same customer data, a Type 2 product dimension, an as-was fact, and a way to say which type fits which attribute.

## Concept

Dimension attributes change. **What should a past report do when they do?** That is the only question an SCD type answers:

| Type | Behaviour | Amina's Nairobi receipts, reported after her move |
|---|---|---|
| 0 | keep the original value forever | Nairobi |
| 1 | overwrite | **Mombasa** (history restated) |
| 2 | new row per version, dated | Nairobi (as it was) |
| 3 | keep one previous value in a column | Nairobi in `previous_county` |
| 4 | current row in one table, history in another | current: Mombasa; history table: both |
| 6 | Type 2 rows + the current value on every row | both views from one table |

Amina bought for 7,700 while in Nairobi (R-1, R-2) and 7,900 while in Mombasa (R-3, R-4): 15,600 in total. The test of every
type is: *what does each say about her spend by county?*

A Type 2 dimension has one row per **version**: `effective_from`, `effective_to`, `is_current`. The fact joins to the version
**valid on the sale date** (an *as-of join*), not to "the current row".

## Worked example

There is no finished SCD model to copy (that is the point of the stage), but the pattern is in the module and below. Sketch on paper first:
for Amina's CRM snapshots (one row per day) -- which days is a *change* visible on? What is the key of a version? What are its
`effective_from` and `effective_to`? Say it aloud before writing SQL.

## Your turn

Fill in [docs/scd-decision-matrix.md](../scd-decision-matrix.md) **before** you start.

1. **Type 1** (`scd1_customers`): one row per customer, latest values.
2. **Type 0** (`scd0_customers`): one row per customer, the **first** values we ever saw.
3. **Type 2** (`scd2_customers`): detect changes in the *tracked* attributes only (`county`, `town`; not `full_name`!), build versions with `effective_from`, `effective_to` (the day before the next starts; `9999-12-31` for current) and `is_current`.
4. **Type 3** (`scd3_customers`): `county` and `previous_county`, `county_changed_date`.
5. **Type 4** (`scd4_customers_current`, `scd4_customers_history`).
6. **Type 6** (`scd6_customers`): Type 2 rows with `current_county` repeated on every version.
7. **Facts:** `fact_sales_as_was` joins `fact_sales` to the Type 2 version valid on the sale date. Then `scd2_products` (BS-800 moves category on 10 Feb) and its fact.
8. `make check STAGE=6`. Read each failure: they are written to teach.
9. Journal 6.1 - 6.5.

<details><summary>Hint 1 -- finding a change</summary>

Window function: for each customer ordered by snapshot date, compare each tracked column with `lag(...)`. A row where the tuple differs from the previous row (or has no previous row) *starts a version*.
</details>
<details><summary>Hint 2 -- the date bounds</summary>

`effective_from` is the snapshot date on which the change was first *seen*. `effective_to` = `lead(effective_from) - 1 day` over the same customer, `coalesce`d to `9999-12-31` for the last version. Why minus one day and not equal to the next start? (Journal 6.3.)
</details>
<details><summary>Hint 3 -- the traps</summary>

Two seeded traps. (1) **17 Feb:** CRM sent upper case for one day. If you compare raw text you create a phantom version
and the "return" to normal creates another -- standardise first (in Silver). (2) **C1002's name correction (3 Feb):** a change
in an *untracked* attribute must not create a version; it is a Type 1 correction.
</details>
<details><summary>Hint 4 -- the as-was join</summary>

```sql
left join {{ ref('scd2_customers') }} c
  on c.customer_id = f.customer_id
 and f.sale_date between c.effective_from and c.effective_to
```
If your ranges overlap by even one day, rows multiply. The test `scd2_integrity` counts that for you.
</details>

## Check yourself

`make check STAGE=6` covers: Amina's three spend views, no phantom versions on 17 Feb, no overlapping or gapping ranges, exactly one current row per customer, BS-800 history, and fact row counts equal before and after the as-was join.

## Pitfalls

- Overlapping or gapped validity ranges.
- A surrogate key built from the business key alone in Type 2 (two versions then share a key).
- Tracking every column as Type 2: a name fix is not history, and your dimension explodes.
- Joining a Type 2 dimension on `is_current = true` and calling the result "as-was".
- Late-arriving data: a sale that is loaded after the customer moved -- which version does it get? (Stage 8 returns to this.)

## Explain it back

Without notes: pick `county`, `loyalty_tier` and `full_name`, choose an SCD type for each and defend it to your coach in two sentences each.

## Stretch

Compare your Type 2 model with dbt's `snapshot` feature. What does each give you? What does a snapshot *not* give you (it records when *dbt* saw the change, not when the change *happened*)?
