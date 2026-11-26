# Migration from the previous version

The previous version created its own VPC and ran in us-east-1 by default. This version runs in af-south-1 inside the Landing Zone VPC, so it is a **side-by-side migration**, not an in-place upgrade. Your existing stack and its state stay untouched until you cut over.

## 0. Before you start

- Keep a checkout of the previous version and do not change its state. You will use it to destroy the old stack at the end.
- If the previous stack already ran in af-south-1, give this stack a different `project_name` (for example `secrets-mgr2`) so global IAM role names and Regional resource names do not collide.

## 1. Deploy the new stack (empty database)

```bash
cp environments/dev/backend.hcl.example environments/dev/backend.hcl
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars   # edit identity and Landing Zone state location
scripts/tf.sh dev init
scripts/tf.sh dev plan
scripts/tf.sh dev apply
```

`scripts/tf.sh` builds the rotation package first (`scripts/build-lambda.sh`; needs python3 and pip). The state key is `aws-secrets-manager/<env>.tfstate`, separate from the old state.

## 2. Move the data (only if the old database holds data)

Choose one:

- **Snapshot**: take a snapshot of the old database, copy it to af-south-1 (an encrypted snapshot needs a key in the destination Region), set `db_snapshot_identifier` in `terraform.tfvars` and apply on a fresh stack. The master password is reset to the generated one and written to the new secret.
- **Dump and restore**: `pg_dump` from the old database and `psql` into the new one from a host inside the Landing Zone VPC.

The old database has `skip_final_snapshot = true`: take a manual snapshot before destroying anything.

## 3. Secret values

The new secret is created with the new database's address and password. Applications switch to the new secret name and Region (`aws_region` in `app/app.py` comes from `AWS_REGION`). The secret name default is unchanged (`rds/prod/db-credentials`) and does not collide across Regions; change `secret_name` in `environments/common.tfvars` if you want an environment-specific name.

## 4. Encryption

The previous customer-managed key stays with the old stack. For prod where governance requires a CMK, create or choose a key in af-south-1 (and one in eu-west-1 for the replica) and set `secret_kms_key_arn` and `replica_kms_key_arn`. Otherwise AWS-managed keys apply.

## 5. Validate

```bash
bash scripts/test_rotation.sh
bash scripts/verify_replication.sh
```

## 6. Retire the old stack

After applications run on the new secret: from the previous checkout run `terraform destroy`. Deleting the old customer-managed key schedules it for deletion after its waiting period; do not cancel that if the new stack does not use it.

## Expect in the plan

New resources only: secret and replica, Lambda and log group, RDS, security groups, the Secrets Manager endpoint (unless the Landing Zone has one), IAM roles (prefixed `<project_name>-<environment>-`), alerts topic, EventBridge rule and alarm. Nothing is created in the Landing Zone.
