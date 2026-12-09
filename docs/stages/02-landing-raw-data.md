# Stage 2 -- Landing raw data

**Time:** about 2 hours · **Module 06:** Part 9 (data lakes), Part 10 (file formats), Appendix A.9
**You finish with:** raw files for the POS, CRM, ERP and inventory in the lake, partitioned by ingest date, with lineage metadata and a manifest.

## Concept

The **raw zone** keeps what each source published, untouched, so you can always replay from it. Files are gzipped CSVs under
`raw/<source>/<entity>/ingest_date=YYYY-MM-DD/<batch_id>.csv.gz` -- the `ingest_date=` partition makes "what arrived on
that day?" a prefix listing, and a batch id (`pos_20260302_01`) names one delivery. Uploads are **idempotent**: landing the
same day twice overwrites the same keys (and the bucket is versioned, so nothing is lost).

## Worked example

```bash
make generate
make land DT=2026-01-01
make land DT=2026-01-01          # again -- what changed? (look at the object versions)
```
Read `src/ingest/upload_raw.py`: where does the checksum come from and why is the gzip `mtime` fixed at 0?

## Your turn

1. Land the first week: `make ingest FROM=...` loads too, so use `scripts/run_range.py` with `--what land`:
   `scripts/env.sh python scripts/run_range.py --from 2026-01-01 --to 2026-01-07 --what land`.
2. **Exercise.** Extend `upload_raw.py` so that each batch also writes a manifest next to the data:
   `raw/<source>/<entity>/ingest_date=D/<batch_id>_manifest.json` with the file's row count, byte size and sha256.
3. Make the **loader** (stage 3) refuse a batch whose row count does not match the manifest (you will do this in stage 3; for now note where it belongs).
4. Journal 2.1 - 2.3.

<details><summary>Hint 1 -- the manifest</summary>

The row count is the number of CSV records minus the header. Count after decompressing; use the `csv` module, not `wc -l` -- why
could a newline inside a quoted field fool `wc -l`?
</details>
<details><summary>Hint 2 -- where</summary>

`land_file()` already builds the body and the metadata. Compute the manifest from the same bytes, then `put_object` it under the manifest key.
</details>
<details><summary>Hint 3 -- shape</summary>

```python
manifest = {"batch_id": ..., "source": ..., "entity": ..., "rows": n, "bytes": len(body), "sha256": digest, "extracted_at": ...}
s3.put_object(Bucket=bucket, Key=key.replace(".csv.gz", "_manifest.json"), Body=json.dumps(manifest).encode(), ContentType="application/json")
```
</details>

## Check yourself

`make check STAGE=2` looks for landed objects, the key layout, lineage metadata and a manifest.

## Pitfalls

- Landing *cleaned* data in the raw zone. If you fix a file before storing it, you can never prove what the source sent.
- Dates in object names must be ISO (`2026-03-02`); anything else sorts wrongly.
- A lake is not a dumping ground: the module's Part 9 shows what happens to a lake with files named `sales_final_v2.csv`.

## Explain it back

Why does the CRM (a daily *full* export) make the raw zone grow differently from the POS (only new lines)? What does that mean for storage and for stage 6?

## Stretch

Convert the landing format to Parquet for one source and compare sizes. What do you lose (readability) and gain (types, columnar reads)? (Part 10.)
