# Data dictionary

All data is synthetic. 120 ingest dates: 2026-01-01 to 2026-04-30. Generated deterministically (seed 42) by
`src/generator/generate.py`; one CSV per source entity per ingest date. Money is in Kenya shillings (KES).

## Sources

### POS -- `pos.sales` (daily, new lines only)
`txn_id, receipt_number, line_number, branch, sold_at, sku, qty, amount, phone, payment, channel, promo, return_flag`
- Two POS vendors: **vendor 1** writes ISO timestamps (`2026-03-02T09:15:22`) and plain amounts; **vendor 2** writes
  `dd/mm/yyyy HH:MM` (day first) and amounts like `KES 1,150.00` or `1,150`.
- `phone` is the loyalty number typed at the till, in several formats. Anonymous shoppers have none.
- `payment` varies in case (`MPESA`, `mpesa`, `Mpesa`); `branch` may be lower-case.
- A line can arrive days late (a till that was offline).

### CRM -- `crm.customers` (daily FULL export of every member)
`customer_id, full_name, phone_number, town, county, loyalty_tier, marketing_consent, date_of_birth, signup_channel, created_at`
- Contains personal data. Restricted. History is not delivered: the CRM overwrites -- you derive it from daily snapshots.
- New members appear over time; some appear **after** their first purchase (late-arriving dimension rows).

### ERP -- `erp.products` (daily full export) and `erp.branches` (published once)
`sku, product_name, brand, pack_size, category, subcategory, department, unit_cost, list_price, is_perishable, is_vat_exempt`
`branch_code, branch_name, town, county, region, format, opened_on`
- 37 SKUs. List prices change occasionally (and are *not* a dimension attribute you track).

### Inventory -- `inv.stock_levels` (nightly snapshot)
`snapshot_date, branch_code, sku, qty_on_hand, unit_cost`  -- 5 branches x 37 SKUs = 185 rows a day.

### E-commerce -- `ecom.orders`, `ecom.order_lines` (from stage 8)
`order_id, customer_id, branch_code, status, placed_at, paid_at, dispatched_at, delivered_at, updated_at` and
`order_id, line_number, sku, qty, amount`.
- Change data capture: every status change (`placed` -> `paid` -> `dispatched` -> `delivered`) arrives as a **new row** of the
  same order. 1,384 orders in total; the latest status of each: 1,323 delivered, 25 dispatched, 25 paid, 11 placed.

## Scripted scenarios

| Scenario | What happens | Where you meet it |
|---|---|---|
| Amina Wanjiru, `C1001` | Westlands (Nairobi) until 14 Mar 2026, Nyali (Mombasa) from 15 Mar. Receipts R-1 (12 Jan, 4,500), R-2 (20 Feb, 3,200), R-3 (28 Mar, 5,100), R-4 (5 Apr, 2,800). Phone `+254712345678`, pays by M-Pesa, buys on no promotion. | stages 5, 6, 7 |
| `C1002` | Name misspelt in the CRM until 3 Feb 2026, then corrected. A Type 1 correction -- it must not create history. | stages 4, 6 |
| `BS-800` Bar Soap | Moves from Household (Home) to Personal Care (Health & Beauty) on 10 Feb 2026. | stages 6, 7 |
| 17 Feb 2026 | The CRM export is UPPER-CASE for one day. | stages 4, 6 |
| Planted POS faults | missing branch (3), negative quantity without a return (4), invalid payment label (3), unknown SKU (3), duplicate lines across days (120 duplicate rows). | stage 4 |

`data/extracts/_faults_answer_key.json` lists every planted fault. Try before you peek.

## Bronze tables (stage 3)

`bronze.<source>_<entity>`: every source column as TEXT, plus `bronze_row_id` (identity), `dwh_load_date`, `dwh_batch_id`
(`pos_20260302_01`), `dwh_source_system`, `dwh_source_file`.

## Expected numbers (use them to check yourself)

| Check | Value |
|---|---|
| Bronze POS rows after 120 days | 28,386 |
| Distinct `txn_id` | 28,266 (so 120 duplicate rows) |
| Silver POS rows / quarantined rows | 28,253 / 13 |
| Silver POS revenue | KES 17,580,183.40 |
| Customers in the CRM | 330 |
| Amina's total | 15,600 (7,700 as it was in Nairobi + 7,900 in Mombasa) |
