# Inmon vs Kimball (and the hybrid in between)

Module 06 Part 2.7 is the reading. This page is the lab: you will *build* both and compare them (stage 7).

## Two questions, two answers

| | Inmon (top-down) | Kimball (bottom-up) | Hybrid / Medallion |
|---|---|---|---|
| Starting point | The enterprise: model *all* the data once | One business process at a time | Land and integrate first, then publish stars |
| Core storage | Normalised (3NF) enterprise data warehouse (EDW) | Conformed dimensional models (stars) | Silver integrates, Gold holds the stars |
| Marts | Dependent: derived from the EDW | The stars *are* the warehouse | Gold marts depend on Silver |
| Integration comes from | The EDW itself | Conformed dimensions (the bus matrix) | Both |
| Strength | One version of the truth, easy to change a source | Fast to deliver, easy for analysts to query | Both, at the cost of two models to maintain |
| Weakness | Slow to first value; heavy up-front modelling | Needs discipline: drift in conformed dimensions gives you independent marts again | More layers to run and explain |

They answer different questions: Inmon asks *how do we integrate the enterprise's data?*, Kimball asks *how do we make
analysis fast and understandable?* Treating them as rivals misses that most real warehouses use both ideas.

## The independent mart: what happens when you do neither

An independent mart is built straight from source systems by one department. It is quick -- and it re-implements the rules.
In the lab, `mart_finance.agg_monthly_revenue_independent` reads Bronze directly. Stage 7 asks you to quantify why its total
(KES 17,766,704.00) disagrees with the other two (KES 17,580,183.40). Three causes add up to the gap *exactly*; the
reconciliation model should let you find them.

<details>
<summary>Tier 1 hint -- where to look</summary>

Open `silver_pos_sales_parsed`. Which of its steps does the independent mart skip? Make a list, then size each step by
querying Bronze with that step undone.
</details>

<details>
<summary>Tier 2 hint -- the three steps</summary>

De-duplication, quarantine rules, and the sign of the amount on returns. Each moves revenue in a different direction or by a
different amount; the amount column in Bronze is *text*.
</details>

<details>
<summary>Tier 3 -- the check figure (reveal only to verify)</summary>

duplicates 87,262.90 + quarantined lines 7,857.30 + returns counted as sales 91,400.40 = 186,520.60, which is exactly
17,766,704.00 - 17,580,183.40. If your three numbers do not add up to that, one of them is measured differently from mine.
</details>

## The bus matrix (your exercise)

Rows are business processes; columns are conformed dimensions. A cross means the process uses that dimension.
Fill it for Duka Bora and keep it in your journal. Starter with the first row done:

| Process | date | branch | product | customer | sale type | order status |
|---|---|---|---|---|---|---|
| Retail sales (POS) | x | x | x | x | x | |
| Inventory (nightly snapshot) | | | | | | |
| Online orders | | | | | | |
| Purchasing (future) | | | | | | |

Questions: which dimension is the most valuable to conform? What happens to the matrix if the CRM and the POS disagree
about what a "customer" is?

## Where the lab puts each idea

| Idea | Where |
|---|---|
| Kimball star | `gold.dim_*`, `gold.fact_sales` (stage 5) |
| Type 2 conformed dimension | `scd_lab.scd2_customers` (stage 6) |
| Inmon EDW (3NF) | `edw.*` (stage 7) |
| Dependent mart | `mart_sales.agg_monthly_sales_by_county` -- reads only `edw` (a test enforces it) |
| Independent mart | `mart_finance.agg_monthly_revenue_independent` |
| Hybrid | the whole pipeline: Silver is the integration layer, Gold the stars |
| Reconciliation | `mart_sales.edw_vs_kimball_reconciliation` |
