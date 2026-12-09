# Stage 1 -- Terraform foundation

**Time:** about 2 hours · **Module 06:** Part 9 (data lakes), Appendix A.9 (lake layout) · Terraform is not in the module; this stage is the lab's addition.
**You finish with:** a versioned, private, tagged lake bucket created by Terraform, with its state kept remotely.

## Concept

Infrastructure as code means the bucket exists because a file says so, and anyone can read, review and recreate it.
Terraform compares three things -- your code, its **state** (what it believes exists) and reality -- and `plan` shows the
difference *before* `apply` changes anything. Floci stands in for AWS, so the provider is pointed at `http://localhost:4566`
(`infra/providers.tf`) with a handful of `skip_*` flags and path-style S3 addressing.

## Worked example

Read, in this order: `infra/versions.tf`, `infra/providers.tf`, `infra/variables.tf`, `infra/bootstrap/main.tf`, `infra/backend.tf.example`.
Then run:

```bash
make tf-bootstrap          # local state; creates the state bucket and lock table
```

Questions as you read: why does `bootstrap/` use *local* state? What would a lock table protect you from?

## Your turn

1. In `infra/lake.tf` write the lake bucket and its settings (the file lists them). Names come from `local.lake_bucket_name`.
2. `make tf-init`, then `make tf-plan`. **Read the plan** and say out loud what each `+` line will create before you apply.
3. `make tf-apply`. Then move the state to the remote backend: rename `infra/backend.tf.example` to `infra/backend.tf`, run `make tf-init` and accept the migration.
4. Run `make tf-plan` again. What does "No changes" prove, and what does it not prove?
5. Journal 1.1 - 1.3.

<details><summary>Hint 1 -- resources</summary>

You need four resources, all keyed on the bucket: `aws_s3_bucket`, `aws_s3_bucket_versioning`,
`aws_s3_bucket_public_access_block` and (if Floci accepts it) `aws_s3_bucket_server_side_encryption_configuration`.
</details>
<details><summary>Hint 2 -- referencing</summary>

The sub-resources take `bucket = aws_s3_bucket.lake.id`. That reference is also how Terraform knows the creation order.
</details>
<details><summary>Hint 3 -- shape of the answer</summary>

```hcl
resource "aws_s3_bucket" "lake" { bucket = local.lake_bucket_name }
resource "aws_s3_bucket_versioning" "lake" {
  bucket = aws_s3_bucket.lake.id
  versioning_configuration { status = "Enabled" }
}
# public access block: four booleans, all true.  Encryption: rule { apply_server_side_encryption_by_default { sse_algorithm = "AES256" } }
```
Tags already arrive from the provider's `default_tags`.
</details>

## Check yourself

`make check STAGE=1` verifies the bucket exists, is versioned, has a public access block and tags, and that the state bucket exists.
If an encryption or lifecycle resource is not supported by your Floci version, that is a finding, not a failure: record it.

## Pitfalls

- Hard-coding the password. It arrives via `TF_VAR_warehouse_password` (from `.env`), never in a `.tf` file or git.
- Remote state is not secret storage: the state file will hold the warehouse password in plain text. Who can read the state bucket?
- `terraform destroy` against the wrong workspace. Stage 10 adds a `prod` environment; build the habit of reading the plan header.

## Explain it back

Explain to your coach what would happen if you deleted the state file but not the bucket, and what `terraform import` is for.

## Stretch

Add a lifecycle rule that expires `quarantine/` objects after 90 days. Add an output for the bucket ARN.
