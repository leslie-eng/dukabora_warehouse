# SCD decision matrix: choose per attribute, not per table

The type decides whether *past reports change when the present changes*. Module 06 Part 8 is the reading; stage 6 builds all
six. Fill in the "Your choice" column **before** you write the SQL -- then check the reasoning against the hints.

| Attribute (dim_customers) | What changes in real life | Your choice (0 / 1 / 2 / 3 / 4 / 6) | Why? |
|---|---|---|---|
| `full_name` | typo corrections (C1002's name) | | |
| `phone_number` / `phone_hash` | a member gets a new number | | |
| `town` | a house move | | |
| `county` | a house move (changes which region's sales she belongs to) | | |
| `loyalty_tier` | promotions and demotions, often | | |
| `marketing_consent` | consent given and withdrawn | | |
| `birth_date` | never (but may be corrected) | | |
| `signup_channel` | never -- it describes how they joined | | |

And for `dim_products`:

| Attribute | What changes | Your choice | Why? |
|---|---|---|---|
| `product_name` | spelling corrections | | |
| `category` / `department` | BS-800 moves from Household to Personal Care | | |
| `list_price` | frequent price changes | | |
| `is_vat_exempt` | a tax rule changes | | |

<details>
<summary>Tier 1 -- three questions to ask of any attribute</summary>

1. Is a change a **correction** (the old value was wrong) or a **real-world change** (the old value was true then)?
2. Would a report from last quarter, re-run today, be *expected* to give the same numbers? 
3. How often does it change, and how many rows would a history cost you?
</details>

<details>
<summary>Tier 2 -- the usual answers, with the reasoning</summary>

- **Corrections** (names, typos) -> **Type 1**. Keeping the wrong spelling as "history" helps nobody.
- **Real-world changes that alter the meaning of past facts** (county, category) -> **Type 2**.
- **Fixed by definition** (birth date, signup channel, "county at signup") -> **Type 0**.
- **Changes very often** (loyalty tier) -> do you need as-was tier on every sale? If yes, a **mini-dimension (Type 4)** keeps the big
  dimension small; if only the current tier matters, **Type 1**.
- **Consent** is a compliance question: you may need to prove what consent was on the day you emailed someone, so a
  history (Type 2 or a separate log) is defensible. Ask: what would a regulator want to see?
- **Prices** change too often and describe the *sale*, not the product: keep the price on the fact (or in a price table), not as a tracked dimension attribute.
- **Planned reorganisation** (sales regions redrawn on 1 July) -> **Type 3**, so both the old and new map can be reported side by side.
- **Both views from one table** (as-was and as-is) -> **Type 6**.
</details>

## What each type costs

| Type | History kept | Fact join | Extra storage | Gotcha |
|---|---|---|---|---|
| 0 | original value only | by business key | none | "original" must be defined: first value we ever saw |
| 1 | none (restates) | by business key | none | last quarter's report changes |
| 2 | every version | **as-of the sale date** | one row per version | overlapping ranges fan the join out; phantom versions from unstandardised text |
| 3 | one previous value | by business key | 2 columns | a second move overwrites the first |
| 4 | full, in a separate table | current: key; as-was: date-range join | a history table | two places to look |
| 6 | full + current on every row | as-of the sale date | Type 2 + 1 column | every change updates all versions of the entity |
