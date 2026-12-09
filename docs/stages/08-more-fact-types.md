# Stage 8 -- More fact types

**Time:** about 3 hours · **Module 06:** Part 7 (fact table types), Part 12 (late-arriving data)
**You finish with:** a periodic snapshot (daily inventory) and an accumulating snapshot (order lifecycle), and the beginnings of an honest answer about late-arriving data.

## Concept

Three fact-table shapes, three kinds of question:

| Type | One row per... | Rows are... | Example |
|---|---|---|---|
| Transaction | event | inserted, never changed | `fact_sales` |
| Periodic snapshot | thing x period | inserted each period | `fact_inventory_daily` (branch x SKU x day) |
| Accumulating snapshot | process instance | **updated** as milestones happen | `fact_order_lifecycle` (one row per order) |

Measures behave differently too. **Additive** measures sum across every dimension (revenue). **Semi-additive** measures sum across some but not
time (stock on hand: add branches, never days). **Non-additive** measures (ratios, unit prices) are never summed.

## Worked example

Trace one order through the raw CDC feed. The e-commerce source sends a **new row every time the status changes**:

```bash
make sql Q="select order_id, status, updated_at from bronze.ecom_orders where order_id = (select min(order_id) from bronze.ecom_orders) order by updated_at"
```
How many rows? Which one should the accumulating snapshot keep -- and what are the milestone dates?

## Your turn

1. **Exercise:** `silver_ecom_orders` -- the latest row per order, with the four milestone timestamps. `silver_ecom_order_lines`.
2. **Exercise:** `fact_inventory_daily` -- grain branch x SKU x day, with `qty_on_hand` (semi-additive), `unit_cost` and `stock_value` (= `qty_on_hand` x `unit_cost`).
3. **Exercise:** `fact_order_lifecycle` -- one row per order, a key to `dim_date` **once per milestone** (a *role-playing* dimension, dates in East Africa Time), and the **hours** between consecutive milestones (one decimal place), plus `current_status`, `order_value` and `line_count`.
4. `make check STAGE=8`. Expected: 1,384 orders; 1,323 delivered, 25 dispatched, 25 paid, 11 placed.
5. A customer buys at a till on Monday and appears in the CRM on Wednesday. What happens to that sale in your fact table today (journal 8.3)? Does it heal itself? How would you make it do so?
6. Journal 8.1 - 8.3.

<details><summary>Hint 1 -- latest row per order</summary>

`row_number() over (partition by order_id order by updated_at desc, dwh_batch_id desc) = 1`. Why the tie-breaker?
</details>
<details><summary>Hint 2 -- the role-playing dimension</summary>

`dim_date` is joined four times under four names (`placed_date_key`, `paid_date_key`, `dispatched_date_key`, `delivered_date_key`). A milestone that has not happened yet gets the `-1` member (the check requires it) and its duration stays NULL. Is "not yet happened" really the same as "unknown"? Many teams add a separate "not applicable yet" member; say which you would choose and why.
</details>
<details><summary>Hint 3 -- semi-additive check</summary>

Sum `qty_on_hand` across branches for one SKU on one day: fine. Sum it across a month: nonsense. The right "average stock level" is the average over days of the sum over branches.
</details>

## Check yourself

`make check STAGE=8`.

## Pitfalls

- Treating an accumulating snapshot like a transaction fact: appending a row per status change makes every order count four times.
- Summing a semi-additive measure over time.
- Forgetting that incomplete lifecycles are the point: milestones are legitimately empty.

## Explain it back

Why must an accumulating snapshot be **updated**, when the module warns that facts are normally insert-only? What does that cost in a columnar warehouse?

## Stretch

Make `fact_sales` carry the *customer version valid when the customer first appeared* -- a late-arriving dimension row -- by rebuilding affected rows. What is the cheapest correct approach?
