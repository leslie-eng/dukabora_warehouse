# Quizzes

Answer on paper (or aloud to your coach) **before** opening the answer. There are no marks: a wrong answer shows you where to look.
For flashcards, import `flashcards.csv` into Anki (File > Import; columns are Tags, Front, Back; the first line is a header, so
tick "first row contains field names" or delete it).

## A. Foundations (stages 0-3)

**A1.** Floci's "Redshift" cluster is really which database?
<details><summary>Answer</summary>PostgreSQL, behind an authentication proxy. SQL, schemas and roles behave like a warehouse; distribution keys, sort keys and columnar storage do not exist.</details>

**A2.** You delete `terraform.tfstate` but leave the bucket in place. What does the next `terraform apply` try to do, and what fixes it?
<details><summary>Answer</summary>It believes nothing exists and tries to create the bucket, which fails (it already exists). `terraform import` adopts the existing resource into state; or restore state from the versioned remote backend.</details>

**A3.** Why must Bronze columns be TEXT?
<details><summary>Answer</summary>So a malformed value never blocks a load and Bronze stays a faithful copy of what arrived. Typing and validation are Silver's job.</details>

**A4.** A load fails halfway through the COPY. Your loader runs DELETE for the batch and then COPY, in separate transactions. What state is Bronze in?
<details><summary>Answer</summary>The batch is deleted and only partly reloaded -- corrupt. Put both in one transaction so a failure rolls everything back.</details>

**A5.** The CRM sends all members every day; POS sends only new lines. How does that change Bronze growth and loading?
<details><summary>Answer</summary>CRM Bronze grows by the full member count per day (a snapshot per day), so it is the history source for SCDs; POS grows by new lines only, so batch-scoped replacement is enough. Both load per batch.</details>

## B. Silver (stage 4)

**B1.** `Bronze 28,386 = Silver 28,253 + ? + ?`
<details><summary>Answer</summary>13 quarantined + 120 duplicates removed.</details>

**B2.** Why quarantine instead of drop?
<details><summary>Answer</summary>Dropped rows cannot be explained, fixed or reconciled. A quarantine with failed_rules lets the source team repair data and lets you prove every row is accounted for.</details>

**B3.** Is a salted SHA-256 hash of a phone number anonymised data?
<details><summary>Answer</summary>No -- it is pseudonymised. Whoever holds the salt (or can guess numbers) may link it back, so it is still personal data under the Kenya Data Protection Act 2019.</details>

**B4.** Why is `txn_id`, not `receipt_number`, the de-duplication key?
<details><summary>Answer</summary>A receipt has several lines; the line item is the grain. De-duplicating on the receipt would delete valid lines.</details>

**B5.** The CRM export on 17 Feb is in upper case. What breaks in stage 6 if Silver does not standardise?
<details><summary>Answer</summary>Change detection sees every customer's name/town/county "change" and "change back": phantom Type 2 versions for the whole customer base.</details>

## C. Kimball (stage 5)

**C1.** Put in order: facts, grain, business process, dimensions.
<details><summary>Answer</summary>Business process, grain, dimensions, facts.</details>

**C2.** A colleague joins the fact to `dim_customers` with an inner join. What happens to anonymous shoppers?
<details><summary>Answer</summary>Their sales vanish from every report. Use a left join to the `-1` unknown member.</details>

**C3.** Which are degenerate dimensions: `receipt_number`, `branch_key`, `line_number`, `payment_method`?
<details><summary>Answer</summary>`receipt_number` and `line_number` (identifiers on the fact without their own table). `branch_key` is a foreign key; `payment_method` lives in the junk dimension.</details>

**C4.** Name one risk of hash-based surrogate keys and one benefit.
<details><summary>Answer</summary>Risk: larger, non-sequential keys (slower joins, more storage). Benefit: identical on every rebuild, no lookup of existing keys needed, so no key drift.</details>

## D. Slowly changing dimensions (stage 6)

**D1.** After Amina moves, what does a Type 1 county report say about her Nairobi receipts?
<details><summary>Answer</summary>Mombasa -- history is restated. Last quarter's published numbers change.</details>

**D2.** Type 2 versions: Nairobi 2026-01-01 to ?, Mombasa from 2026-03-15. What is the Nairobi `effective_to`?
<details><summary>Answer</summary>2026-03-14 (the day before the next version starts).</details>

**D3.** A sale on 2026-03-15 matches two versions. What went wrong?
<details><summary>Answer</summary>Overlapping ranges (for example effective_to set equal to the next start). The join fans out and the fact is double-counted.</details>

**D4.** Choose a type: `birth_date`, `loyalty_tier`, `full_name` (typo fix), `county`.
<details><summary>Answer</summary>Typical answers: Type 0, Type 1 or a mini-dimension (Type 4), Type 1, Type 2. The reasoning matters more than the label: correction vs real-world change, how often, and whether past reports should keep it.</details>

**D5.** What does Type 6 give you that Type 2 does not?
<details><summary>Answer</summary>The current value on every historical row, so you can report "by county as it was" and "by county as it is now" from one table.</details>

**D6.** Why does dbt's `snapshot` not replace a Type 2 model built from daily snapshots?
<details><summary>Answer</summary>A dbt snapshot records when dbt *noticed* a change, not when it happened, and starts only from the day you run it. Daily CRM snapshots held in Silver let you rebuild history and reason about when it occurred.</details>

## E. Inmon, Kimball and marts (stage 7)

**E1.** Which approach starts with a normalised enterprise model?
<details><summary>Answer</summary>Inmon (top-down), with dependent marts derived from the EDW.</details>

**E2.** Why is the independent mart's revenue higher than the others?
<details><summary>Answer</summary>It skips de-duplication (+87,262.90), the quarantine rules (+7,857.30) and the negative sign on returns (+91,400.40): +186,520.60 in total.</details>

**E3.** Where in the Medallion layout would Inmon's EDW and Kimball's marts sit?
<details><summary>Answer</summary>Silver plays the integration role of the EDW; Gold holds the dimensional marts; Bronze is outside both (raw landing).</details>

**E4.** For 5 branches and 4 sources, why might a hybrid be enough, and what would push you towards a fuller EDW?
<details><summary>Answer</summary>Few sources and a small team mean the cost of a full normalised EDW outweighs its benefits. Many sources, many teams re-using the same entities, frequent source changes and audit needs push towards a stronger integration layer.</details>

## F. Fact types and pipelines (stages 8-10)

**F1.** Which can you sum across time: revenue, stock on hand?
<details><summary>Answer</summary>Revenue only. Stock on hand is semi-additive: sum across branches, take the last or average across days.</details>

**F2.** An order moves placed -> paid -> dispatched. In an accumulating snapshot, how many rows does it have?
<details><summary>Answer</summary>One, updated at each milestone; milestones not reached have the `-1` date key and NULL durations.</details>

**F3.** Why `>=` rather than `>` on the incremental high-water mark, with `unique_key` set?
<details><summary>Answer</summary>If a previous run failed partway through a day, `>` would skip the unfinished rows; `>=` re-reads the day and `unique_key` replaces rows without duplicating.</details>

**F4.** The Silver view changes a business rule for returns. Does the incremental fact heal itself?
<details><summary>Answer</summary>No: it only processes new rows. A rule change needs a full refresh of the affected model. That is a trade-off you accept with incremental models.</details>

## G. Governance and capstone (stages 9-12)

**G1.** The analyst can read `gold.fact_sales` but gets "permission denied for schema gold". What is missing?
<details><summary>Answer</summary>`GRANT USAGE ON SCHEMA gold`. Table privileges are not enough.</details>

**G2.** After `dbt build`, the analyst loses access. Why?
<details><summary>Answer</summary>dbt dropped and recreated the tables; grants were attached to the old objects. Re-apply grants after builds, or use dbt's `grants` config.</details>

**G3.** Give one reason to choose an OBT and one to refuse it.
<details><summary>Answer</summary>Choose: a read-heavy dashboard with stable dimensions and a need for simplicity and speed. Refuse: dimensions that change (the same fix across millions of rows) or many consumers needing different slices.</details>

**G4.** What belongs in each place: git, `.env`, Terraform variables, a secrets manager?
<details><summary>Answer</summary>Git: code and `.env.example` placeholders. `.env`: local lab configuration, never committed. Terraform variables: environment differences that are not secret. Secrets manager: real passwords, salts and keys.</details>
