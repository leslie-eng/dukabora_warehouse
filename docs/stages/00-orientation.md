# Stage 0 -- Orientation and setup

**Time:** about 1 hour · **Module 06:** Parts 1-3 (analytical storage, data warehousing, OLTP vs OLAP)
**You finish with:** Floci running, `.env` in place, `make doctor` green, and a feel for the shape of the data.

## Concept

A warehouse exists because questions like *"where did the customer live when she bought this?"* cannot be answered by the
systems that run the shop (they overwrite), and because four systems that disagree about a "customer" need one integrated,
history-keeping place to be reconciled. The lab emulates the cloud pieces locally so mistakes cost nothing: **Floci** answers
AWS API calls on port 4566, **Terraform** describes what should exist, **dbt** builds and tests the models.

## Worked example

Nothing to build yet. Run this and read what comes out:

```bash
make setup && make up
make doctor
make generate
make test
head -3 data/extracts/pos/sales/ingest_date=2026-03-02/pos_20260302_01.csv
head -3 data/extracts/crm/customers/ingest_date=2026-03-02/crm_20260302_01.csv
```

## Your turn

1. Get `make doctor` to show no red line. Read each line it prints: do you know what it is checking and why?
2. Open the POS file above. Find two things a warehouse would have to fix before the data is usable. (List them; stage 4 will make you fix them.)
3. Compare one customer's row on 2026-03-14 and 2026-03-15 (`grep C1001 data/extracts/crm/customers/*/crm_2026031[45]_01.csv`). What changed? Which of your source systems *remembers* the old value?
4. Answer journal questions 0.1 and 0.2.

<details><summary>Hint 1 -- if `make doctor` is red</summary>

Fix the first red line only; the lines are in the order you would meet them. Docker not reachable is the usual first one.
</details>
<details><summary>Hint 2 -- if Floci will not start</summary>

`docker compose logs floci`. The container needs the Docker socket. See the first-run checklist in
[troubleshooting](../troubleshooting.md).
</details>
<details><summary>Hint 3 -- question 2</summary>

Look at the timestamps and the `amount` column of the two POS vendors, then at the `payment` column.
</details>

## Check yourself

`make check STAGE=0` runs the doctor. Green means your machine is ready, nothing more.

## Pitfalls

- Committing `.env`. It is in `.gitignore`; keep it that way. The values are lab placeholders, but build the habit.
- Running bare `dbt` or `terraform` without `.env` loaded. Use the `make` targets or `scripts/env.sh`.

## Explain it back

In two sentences each, to your coach: *why can't the POS system answer the Amina question?* and *what is the difference
between a warehouse, a lake and a lakehouse?*  (Journal 0.1.)

## Stretch

Read `src/generator/generate.py`'s docstring and guess which planted problem is hardest to detect. Check your guess in stage 4.
