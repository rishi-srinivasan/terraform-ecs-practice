# terraform-ecs-practice — command runbook

Personal notes on how to drive this repo. All Terraform commands run from
`infrastructure/`; pre-commit runs from the repo root.

State lives in S3 (`aws-tf-state-lockfile-personal-user-947445993574`) with
native S3 locking via `use_lockfile` — there is no DynamoDB table.

---

## 0. One-time bootstrap (only if the state bucket does not exist yet)

Chicken-and-egg: `backend.tf` points at a bucket that `terraform.tf` is
responsible for creating. On a fresh account you must create the bucket with
local state first, then migrate that state into it.

Check whether this applies to you:

```bash
aws s3api head-bucket --bucket aws-tf-state-lockfile-personal-user-947445993574
```

A `404 Not Found` means you need this section. No output means the bucket
exists — skip to step 1.

```bash
cd infrastructure

# Hide the backend so Terraform uses local state
mv backend.tf backend.tf.bootstrap-disabled

terraform init
terraform apply          # creates the bucket + versioning/encryption/PAB

# Restore the backend and move local state into S3
mv backend.tf.bootstrap-disabled backend.tf
terraform init -migrate-state    # answer "yes" when prompted to copy state
```

After this, `terraform.tfstate` is in S3 and the local copy
(`terraform.tfstate.backup`) can be deleted. Both are gitignored.

---

## 1. Init the backend

```bash
cd infrastructure
terraform init
```

Use `-reconfigure` if you changed `backend.tf`, or `-upgrade` to pull newer
provider versions into `.terraform.lock.hcl`.

## 2. Format

```bash
terraform fmt -recursive
```

Add `-check -diff` to see what would change without writing.

## 3. Regenerate the module docs

```bash
terraform-docs markdown table --output-file README.md --output-mode inject .
```

This rewrites the block between the `BEGIN_TF_DOCS` / `END_TF_DOCS` markers in
`infrastructure/README.md`. Do not hand-edit inside those markers.

## 4. Lint

```bash
tflint --init        # first run only, or after changing .tflint.hcl
tflint --recursive
```

## 5. Validate

```bash
terraform validate
```

## 6. Plan

```bash
terraform plan -out=tfplan
```

## 7. Apply

```bash
terraform apply tfplan
```

Applying a saved plan file skips the interactive prompt, since the plan was
already reviewed in step 6. To plan and apply in one go instead:

```bash
terraform apply
```

---

## Pre-commit

The config lives at `infrastructure/.pre-commit-config.yaml`, which is *below*
the git root, so `-c` is required:

```bash
cd "$(git rev-parse --show-toplevel)"
pre-commit run --all-files -c infrastructure/.pre-commit-config.yaml
```

To have the hooks fire automatically on commit:

```bash
pre-commit install --config infrastructure/.pre-commit-config.yaml
pre-commit install --config infrastructure/.pre-commit-config.yaml --hook-type commit-msg
```

The second line is needed for `gitlint`, which is a `commit-msg`-stage hook and
never runs under `--all-files`. It enforces Conventional Commits style, so
commit messages need a `type: subject` form, e.g. `feat: add ecs cluster`.

Moving `.pre-commit-config.yaml` to the repo root would let you drop every `-c`
and `--config` flag above.

## Destroy

`aws_s3_bucket.tf_state` is protected by `prevent_destroy = true`, so a
`terraform destroy` will fail on it by design — the state bucket cannot be
destroyed by the config it stores. Removing it is a deliberate manual act:
delete all object versions first, then the bucket, then the local state.
