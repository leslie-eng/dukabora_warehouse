# Duka Bora Warehouse Lab

Learn data warehousing by building one, in stages, on your own laptop: **Floci** (a free local AWS emulator),
**Terraform** (infrastructure as code), **dbt** (transformations and tests) and a little Python.
It is built around the case study in LuxDevHQ Module 06 (*Data Warehousing, Data Lakes and Data Modeling*): a
Kenyan retailer, **Duka Bora Retail Ltd**, with five branches and four source systems whose data you have to turn
into something the business can trust.

You will practise:

- **Medallion layers** (Bronze, Silver, Gold) and the naming conventions of Module 06 Part 14
- **Kimball**: grain, facts, conformed dimensions, a bus matrix, unknown members
- **Inmon**: a normalised (3NF) enterprise warehouse with dependent data marts, and why an *independent* mart disagrees
- **Slowly changing dimensions**: Types 0, 1, 2, 3, 4 and 6, chosen per attribute, with Amina Wanjiru's house move
- **Fact types**: transaction, periodic snapshot, accumulating snapshot
- **Quality and governance**: quarantine, reconciliation, pseudonymisation, roles, least privilege
- **Operations**: idempotent loads, incremental models, environments, an architecture decision record

> **How it teaches.** Every stage has a short concept, a *worked example already in the repo*, and then *your turn*.
> Acceptance tests start red and turn green as you finish each exercise. Hints come in three tiers -- try the
> question first, open a hint only when stuck. There are no marks: a failing check is information.
> Your own explanations go in the [Design journal](#design-journal) below.

## The story in one minute

Duka Bora has five branches (Nairobi, Mombasa, Nakuru, Kisumu, Eldoret) and four systems that do not agree with each
other: a **POS** (two vendors, two date formats), a **CRM** (loyalty members, personal data), an **ERP** (products and
branches) and an **inventory** feed; from stage 8 an **online shop** joins. Over 120 days (1 Jan - 30 Apr 2026) the data
contains *planted* problems -- duplicates, a missing branch, a negative quantity without a return, an invalid payment label,
an unknown SKU, one day of upper-case CRM text, a misspelt name that is later corrected, a product that changes category,
and **Amina Wanjiru** (customer `C1001`), who moves from Westlands, Nairobi to Nyali, Mombasa on 15 March and spends
KES 15,600 in four receipts. Her move is the test case for every SCD type: *how much did Nairobi customers spend, versus Mombasa?*
(The guide's answer: 7,700 and 7,900 -- if your dimension remembers where she lived.)

## Architecture

```
 generator (Python)            LAKE (S3 in Floci)            WAREHOUSE (Redshift in Floci = PostgreSQL)
 deterministic CSVs  --land-->  raw/<source>/<entity>/   --load-->  bronze   (raw TEXT + dwh_ columns)
 POS CRM ERP INV ECOM          ingest_date=YYYY-MM-DD/              |  dbt
                               <batch>.csv.gz                       v
                                                         silver (typed, clean)  +  quarantine (rejected rows)
                                                              |                         \
                                   .--------------------------+--------------------------\--------.
                                   v  (Kimball, bottom-up)                (Inmon, top-down)         v  (anti-pattern)
                         gold: dim_* and fact_* stars            edw: 3NF tables -> mart_sales     mart_finance: built
                         + scd_lab (Types 0-6)                   (dependent marts)                 straight from Bronze
                                   \_____________ stage 7: reconcile all three  ______________/
 Terraform (infra/) creates the bucket and the cluster.  scripts/check_stage.py + dbt acceptance tests give feedback.
```

More in [docs/architecture.md](docs/architecture.md).

## Quick start

```bash
git init   # optional, but you will want history for your own solutions
make setup           # virtualenv, dependencies, .env from .env.example
make up              # start Floci (needs Docker)
make doctor          # checks tools, .env, Floci -- fix the first red line
make generate        # create 120 days of synthetic extracts in data/extracts
make test            # sanity-check the generator
```

Then open [stage 0](docs/stages/00-orientation.md) and follow the stages in order. Handy at any time:

| Command | What it does |
|---|---|
| `make help` | list every target |
| `make check STAGE=5` | run the feedback for one stage (red = something to look at) |
| `make sql Q="select count(*) from silver.pos_sales"` | query the warehouse |
| `make dbt-run M=dim_products` | rebuild one model while you iterate |
| `make dbt-test M=tag:stage5` | run just one stage's tests |

## The stages

| # | Stage | You build | Key ideas | Time |
|---|-------|-----------|-----------|------|
| 0 | [Orientation and setup](docs/stages/00-orientation.md) | A working lab: Floci running, `.env`, `make doctor` green | Warehouse vs lake vs lakehouse; why emulate AWS | 1 h |
| 1 | [Terraform foundation](docs/stages/01-terraform-foundation.md) | The lake bucket (versioned, private, tagged) and remote state, as code | IaC, state, plan/apply, least blast radius | 2 h |
| 2 | [Landing raw data](docs/stages/02-landing-raw-data.md) | Raw files in the lake, partitioned by ingest date, with lineage metadata and a manifest | Raw zone, partitions, idempotent uploads, checksums | 2 h |
| 3 | [Warehouse and Bronze](docs/stages/03-warehouse-and-bronze.md) | An emulated Redshift cluster (Terraform) and an idempotent, audited Bronze loader | Bronze rules, batch-scoped loads, audit log | 3 h |
| 4 | [Silver with dbt](docs/stages/04-silver-with-dbt.md) | Cleaned, typed, de-duplicated Silver; a quarantine; a reconciliation test | Silver rules, data quality, pseudonymisation, dbt tests | 3 h |
| 5 | [Kimball Gold](docs/stages/05-kimball-gold.md) | A star schema: conformed dimensions, a sales fact, unknown members | Grain, facts vs dimensions, surrogate keys, bus matrix | 3-4 h |
| 6 | [Slowly changing dimensions](docs/stages/06-slowly-changing-dimensions.md) | SCD Types 0, 1, 2, 3, 4 and 6 for Amina, a Type 2 product dimension, an as-was fact | SCD per attribute, effective dating, as-of joins | 4 h |
| 7 | [Inmon vs Kimball](docs/stages/07-inmon-vs-kimball.md) | A normalised EDW, a dependent mart, an independent mart, and a reconciliation of all three | 3NF, top-down vs bottom-up, dependent vs independent marts, hybrid | 4 h |
| 8 | [More fact types](docs/stages/08-more-fact-types.md) | A periodic snapshot (inventory) and an accumulating snapshot (order lifecycle) | Semi-additive measures, accumulating rows, CDC | 3 h |
| 9 | [Governance and security](docs/stages/09-governance-and-security.md) | Roles, least-privilege grants, an analyst-safe view, a PII leak scan | RBAC, masking, minimisation, Kenya DPA 2019 | 2 h |
| 10 | [Pipelines and environments](docs/stages/10-pipelines-and-environments.md) | An incremental fact proven equal to a full rebuild; dev/prod with Terraform; CI | Incremental loads, idempotency, environments | 3 h |
| 11 | [Performance and physical design](docs/stages/11-performance.md) | One Big Table vs the star; query plans; the Redshift choices you cannot test here | Denormalisation trade-offs, distribution and sort keys, cost | 2 h |
| 12 | [Capstone](docs/stages/12-capstone.md) | An architecture decision record for Duka Bora and an operations checklist | Choosing and defending an architecture; operating it | 4 h |

You can pause between stages; each one leaves the repo in a state that the next one builds on.
Stages 4 to 11 each ship a few **worked models** (complete, to read and learn from) and a few **exercise models**
(typed, empty skeletons that build but return no rows, so the tests are red until you write the SQL).

## How feedback works

- `make check STAGE=n` builds that stage (and everything upstream) and prints one line per failed check, for example
  `fact_sales: row count differs from silver.pos_sales`. Fix the first one, run again.
- The **acceptance tests** live in `dbt/tests/acceptance/`. Read them: they are the specification. Several use numbers
  taken from the Module 06 guide (Amina's 7,700 / 7,900 / 15,600; the Part 12 six-row Silver walk-through).
- The generator writes an answer key of every planted fault to `data/extracts/_faults_answer_key.json`.
  Resist it until you have tried; then compare.
- **Reference solutions are deliberately not included.** Stuck? Open the next hint tier, or ask your coach (Claude)
  for a hint, a quiz, or a *review* of your SQL rather than a rewrite. Explaining a result back in your own words
  is the fastest way to find out whether you really have it.

## Project map

```
README.md                     this file, including your design journal
Makefile  compose.yaml        commands; Floci (+ optional plain PostgreSQL)
.env.example                  every setting, with lab-only placeholders (copy to .env, never commit it)
infra/                        Terraform: providers pointed at Floci, lake.tf and warehouse.tf are your exercises, bootstrap/ for remote state
src/generator/                the deterministic Duka Bora data generator (read-only; seed 42)
src/ingest/  src/load/        land files in the lake; load them into Bronze (stage 3 fixes the loader)
dbt/models/silver/            worked: branches, products, POS + quarantine.  exercises: CRM, inventory, e-commerce
dbt/models/gold/              worked: dim_date, dim_branches.  exercises: the rest of the star, snapshots, safe view, incremental, OBT
dbt/models/scd_lab/           exercises: SCD Types 0, 1, 2, 3, 4, 6 + product Type 2 + as-was fact
dbt/models/edw/               worked: counties, branches, departments, categories, products.  exercises: the rest of the 3NF EDW
dbt/models/marts_*            a dependent mart (exercise) and an independent mart (worked anti-pattern) + reconciliation
dbt/tests/acceptance/         the acceptance tests -- your specification
warehouse/governance.sql      stage 9 exercise
docs/                         architecture, data dictionary, Inmon vs Kimball, SCD decision matrix, troubleshooting, stage guides
study/                        flashcards.csv (Anki-friendly) and quizzes.md
ci/                           an example CI workflow for stage 10
```

## What is real and what is emulated

- **Floci** implements AWS APIs locally. Its "Redshift" is an ordinary PostgreSQL container behind an authentication
  proxy: you get SQL, schemas, roles, transactions and dbt -- you do **not** get columnar storage, distribution keys, sort
  keys, `COPY` from S3 with an IAM role, or Redshift's workload management. Stage 11 makes you reason about those on paper.
- The lab was assembled and tested against a plain PostgreSQL and a Python S3 stand-in (moto), including the whole dbt
  project. It has **not** been run against a live Floci container or a real Terraform binary (see the first-run
  checklist in [docs/troubleshooting.md](docs/troubleshooting.md)). Expect the odd Floci-version surprise in stages 1 and 3,
  and treat it as part of the exercise: there is a plan B for each.
- Surrogate keys are **hash-based** (stable across rebuilds), not identity columns as in the module's Appendix A.
  Stage 5 asks you to weigh the two.

## Design journal

Answer in your own words, here, as you go. Short is fine; honest is better than polished. Your coach may ask you to
explain an answer back, or to defend it against the opposite view.

### Stage 0 -- Orientation and setup

**0.1** In your own words: what is the difference between a data warehouse, a data lake and a lakehouse? Which one does this lab build, and why is there still a lake in it?

> **Your answer:**
> A data warehouse is a central analytical database that intergrates data from operational sources, keeps it over long periods, and organises it so the business can query it reliably and fast.
> A data lake is a central repository that stores large volumes of data in its native format on low-cost, scalable storage, usually cloud object storage.
> A data lakehouse is an architecture that brings warehouse-style data management directly to data stored in open file formats on low-cost object storage.

**0.2** What does emulating AWS on your laptop buy you? Name two things it can never tell you, which you would have to verify on real AWS.

> **Your answer:**
> Emulating AWS saves on cost by the fact that you don't need to pay for using their services and you don't have to deal with account and password related issues. 
> Emulating AWS will never tell you how your app behaves under real cloud permissions, quotas, network conditions or regional quirks.

**0.3** After data inspection of the pos, crm, erp and inv, I spotted some common errors that would prevent the data from being loaded and valuable information to be extracted. when you grep C1001 data/extracts/crm/customers/*/crm_2026031[45]_01.csv you notice the location of the same user has changed.


### Stage 1 -- Terraform foundation

**1.1** Why does Terraform keep state? What goes wrong if two people apply from two laptops?

> **Your answer:**
>
>

**1.2** Why is versioning switched on for a raw bucket? What would you lose without it?

> **Your answer:**
>
>

**1.3** What is the blast radius of `terraform destroy` in this lab, and what would you put in place before running it against production?

> **Your answer:**
>
>

### Stage 2 -- Landing raw data

**2.1** Why land the files untouched under `ingest_date=` partitions instead of loading them straight into the warehouse?

> **Your answer:**
>
>

**2.2** What do the sha256 metadata and your manifest protect you from?

> **Your answer:**
>
>

**2.3** The CRM sends the full member list every day; POS sends only that day's lines. How should that difference change how you load each?

> **Your answer:**
>
>

### Stage 3 -- Warehouse and Bronze

**3.1** Why is TRUNCATE-then-load the wrong fix for a re-run Bronze load (module Appendix B #5)? What does delete-by-batch give you instead?

> **Your answer:**
>
>

**3.2** Why are Bronze columns all TEXT?

> **Your answer:**
>
>

**3.3** Floci's "Redshift" is PostgreSQL. List what you would change, or add, to run this on real Redshift (think: loading from S3, distribution, sorting, workload).

> **Your answer:**
>
>

### Stage 4 -- Silver with dbt

**4.1** For each planted fault (missing branch, negative quantity, bad payment label, unknown SKU, duplicates) you chose to fix, drop or quarantine. What did you choose, and why?

> **Your answer:**
>
>

**4.2** Why must `Bronze = Silver + quarantined + duplicates removed` always hold? What would a gap tell you?

> **Your answer:**
>
>

**4.3** Phone numbers: why hash instead of delete or keep? Is a salted hash still personal data (module Part 15)? Where does your salt live, and who can read it?

> **Your answer:**
>
>

### Stage 5 -- Kimball Gold

**5.1** State the grain of `fact_sales` in one sentence. What would break if a colleague changed it to one row per receipt?

> **Your answer:**
>
>

**5.2** Which columns are degenerate dimensions, and why is there no `dim_receipts` table?

> **Your answer:**
>
>

**5.3** Why an unknown member (`-1`) instead of a NULL key or dropping the row?

> **Your answer:**
>
>

**5.4** This lab builds surrogate keys by hashing the business key; the module recommends identity columns. Compare them on stability, rebuild safety, size, join speed and late-arriving data.

> **Your answer:**
>
>

**5.5** Fill in the bus matrix for Duka Bora (rows = business processes, columns = conformed dimensions). Which dimensions are conformed across sales, inventory and online orders?

> **Your answer:**
>
>

### Stage 6 -- Slowly changing dimensions

**6.1** For each customer attribute (`full_name`, `phone_number`, `town`, `county`, `loyalty_tier`, `marketing_consent`, `birth_date`, `signup_channel`) choose an SCD type and justify it. Use docs/scd-decision-matrix.md.

> **Your answer:**
>
>

**6.2** Which published report would silently change if Finance's customer dimension were Type 1 and Amina moved?

> **Your answer:**
>
>

**6.3** Why is `effective_to` the day BEFORE the next version starts? Which bug appears with overlapping ranges?

> **Your answer:**
>
>

**6.4** When would you pick Type 4 or Type 6 over plain Type 2?

> **Your answer:**
>
>

**6.5** Why are `list_price` and `unit_cost` not tracked in `scd2_products`? Where do price changes belong?

> **Your answer:**
>
>

### Stage 7 -- Inmon vs Kimball

**7.1** Compare the Kimball star and the Inmon EDW you built: what is easier to query, what is easier to change, and who is the user of each?

> **Your answer:**
>
>

**7.2** The independent mart disagrees with the other two. Decompose the gap into its causes. Which number would the finance director trust, and why?

> **Your answer:**
>
>

**7.3** Draw where the Medallion layers sit relative to Inmon and Kimball: which layer plays the EDW, which plays the marts?

> **Your answer:**
>
>

**7.4** For Duka Bora today (5 branches, 4 sources, a small team) which approach do you recommend? What would change at 500 branches and 40 sources?

> **Your answer:**
>
>

### Stage 8 -- More fact types

**8.1** Why is `qty_on_hand` semi-additive? How would you report "average stock level" correctly?

> **Your answer:**
>
>

**8.2** Why does an accumulating snapshot update rows, unlike a transaction fact? What does that cost you?

> **Your answer:**
>
>

**8.3** A customer buys at a till on Monday but only appears in the CRM on Wednesday. What happens to that sale in your pipeline today? Does it heal itself, and why (or why not)?

> **Your answer:**
>
>

### Stage 9 -- Governance and security

**9.1** Which roles did you create, and what is each one denied? Define least privilege in a sentence.

> **Your answer:**
>
>

**9.2** Pseudonymisation vs anonymisation: which have you done to phone numbers? What must still be true under Kenya's Data Protection Act 2019?

> **Your answer:**
>
>

**9.3** Why did the grants vanish when dbt rebuilt your tables? How would you make that permanent?

> **Your answer:**
>
>

### Stage 10 -- Pipelines and environments

**10.1** Why should an incremental model filter on when a row ARRIVED (`dwh_load_date`) rather than when it was SOLD (`sold_at`)?

> **Your answer:**
>
>

**10.2** What does idempotent mean for your pipeline? How did you prove the incremental fact is?

> **Your answer:**
>
>

**10.3** How would you separate dev from prod here? What belongs in git, what in `.env`, what in Terraform variables, and what in a secrets manager?

> **Your answer:**
>
>

### Stage 11 -- Performance and physical design

**11.1** Compare the star with your One Big Table: storage, speed, flexibility, and correctness when a dimension changes.

> **Your answer:**
>
>

**11.2** On real Redshift, what DISTKEY and SORTKEY would you choose for `fact_sales` and for each dimension? You cannot test it here -- argue it.

> **Your answer:**
>
>

**11.3** What did the query plan of the Amina report tell you? Which join or scan dominates?

> **Your answer:**
>
>

### Stage 12 -- Capstone

**12.1** Write an architecture decision record (ADR) for Duka Bora: context, options considered (Kimball, Inmon, hybrid, Data Vault, OBT), decision, consequences.

> **Your answer:**
>
>

**12.2** List five things you would monitor in production, and the alert for each.

> **Your answer:**
>
>

**12.3** What did this lab NOT teach you? Make an honest list and decide what to learn next.

> **Your answer:**
>
>


## Sources

- LuxDevHQ Module 06, *Data Warehousing, Data Lakes and Data Modeling* (Parts 2, 6, 8, 12, 14, 15, 17 and Appendices A and B).
- Floci documentation: https://floci.io and https://github.com/floci-io/floci
- dbt documentation: https://docs.getdbt.com  (unit tests, tests, incremental models)
- Terraform AWS provider: https://registry.terraform.io/providers/hashicorp/aws/latest/docs
