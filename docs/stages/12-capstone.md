# Stage 12 -- Capstone

**Time:** about 4 hours · **Module 06:** Parts 1-15, Appendix B (common errors) and the case study as a whole
**You finish with:** an architecture decision record for Duka Bora, an operations checklist, and an honest list of what to learn next.

## Concept

The rest of the lab built things. This stage is about **choosing and defending** and **operating**. An architecture decision record (ADR) is a
short document: the context, the options you really considered, the decision, and the consequences you accept -- written so that someone
reading it in a year understands *why*, including what would make you reverse it.

## Worked example

Read this skeleton once, then write your own. (It is deliberately about a different question, so you cannot copy it.)

> **ADR-001: store raw files as gzipped CSV**
> *Context:* three sources send CSV; the team can read it; volumes are small.
> *Options:* keep CSV / convert to Parquet on landing / convert in Silver.
> *Decision:* keep CSV in raw, convert in Silver. *Consequences:* raw stays an exact copy; Silver pays the parsing cost once; revisit above ~100 GB/day.
> *Reversal trigger:* a source starts sending nested JSON, or a query scan bill grows more than 3x.

## Your turn

1. **Run the whole lab clean.** `make reset-bronze`, `make ingest FROM=2026-01-01 TO=2026-04-30`, `make dbt-build`, `make governance`, `make check STAGE=12`. Every acceptance test should be green. If one is not, you have an unfinished exercise: find it.
2. **Write the ADR** (journal 12.1): Duka Bora's architecture -- Kimball, Inmon, hybrid, Data Vault or OBT. Use what you measured in stages 5-11, not what you read. Include 5 branches *today* and what changes at 500 branches and 40 sources.
3. **Operations (journal 12.2):** five things you would monitor in production and the alert for each. Think: freshness, volume anomalies, failed tests, quarantine rate, cost, access changes.
4. **Review your own Terraform.** Run `terraform plan` and read it as a stranger would. What would you refuse to approve in a pull request?
5. **Honest gaps (journal 12.3):** what did this lab NOT teach you? (Hint: orchestration, streaming, a real Redshift distribution test, CDC from a real database, security beyond grants, cost, a BI tool.) Pick the next one.
6. Optional: explain the whole pipeline to your coach in five minutes, with no notes, from a blank page.

<details><summary>Hint 1 -- what a good ADR contains</summary>

At least three genuine options with a real downside for the one you pick, a decision a stranger can restate in one sentence, and at least one consequence you accept *knowingly*.
</details>
<details><summary>Hint 2 -- monitoring</summary>

For each item: what is measured, how often, what threshold, who is told. "Row count of yesterday's POS batch is more than 30% below the same weekday last week" is an alert; "check the data" is not.
</details>
<details><summary>Hint 3 -- the questions people forget</summary>

What happens when a source is late? When a batch is loaded twice? When someone renames a column? When a bad row appears that no rule anticipated? Where does each answer live: Terraform, dbt, the loader, a runbook?
</details>

## Check yourself

`make check STAGE=12` runs the complete dbt build and the source freshness check. Green means the system works; it does not mean the ADR is good -- that is for your coach.

## Pitfalls

- An ADR that picks the fashionable answer without a reversal trigger.
- A monitoring list that cannot page anyone.
- Deleting failing tests to finish the lab.

## Explain it back

Defend your ADR to a sceptical finance director who has just been told by the independent mart that revenue is KES 186,520.60 higher than yours.

## Stretch

Wire the lab to a real scheduler (cron, GitHub Actions on a schedule, Airflow, Dagster) so that a new day's data lands, loads and builds without you.
