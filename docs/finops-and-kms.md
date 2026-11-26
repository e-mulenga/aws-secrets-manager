# FinOps and encryption

## Encryption statement

Dev/Test use AWS-managed keys. Prod uses a customer-managed key (CMK) where governance requires it, following the Landing Zone `key_strategy`.

The Landing Zone `key_strategy` is `aws-managed` and `shared_kms_keys.rds.arn` is null, so:

| Resource | Encryption |
|---|---|
| Secret | AWS-managed `aws/secretsmanager`, or a CMK from `secret_kms_key_arn` (or `shared_kms_keys.secrets.arn` when the Landing Zone exports one) |
| Secret replica (eu-west-1) | AWS-managed key, or `replica_kms_key_arn` |
| RDS storage and snapshots | `shared_kms_keys.rds.arn` when exported, else AWS-managed `aws/rds` |
| Lambda logs and environment | CloudWatch Logs default, AWS-managed `aws/lambda` |
| SNS alerts topic | Unencrypted at rest by design (ADR-4); messages carry secret names and states, never values |
| In transit | TLS to Secrets Manager; `sslmode=require` to PostgreSQL |

When a CMK is supplied, the IAM policies add `kms:Decrypt` for that key only; with no CMK the statements are omitted.

## Cost drivers

| Service | Billing | Guard |
|---|---|---|
| Secrets Manager | Per secret per month and per API call; each replica counts as a secret | One secret; replication switchable (`enable_cross_region_replication`) |
| RDS | Instance hours, storage, backups | db.t3.micro, single-AZ outside prod, gp3 20 GB |
| Interface endpoint | Per endpoint-AZ hour and per GB | Created only if the Landing Zone has no secretsmanager endpoint; `create_secretsmanager_endpoint` |
| Lambda | Per invocation | Runs once per rotation (30 days) |
| CloudWatch | Logs, alarm | 365-day retention, one alarm |
| Enhanced monitoring | Per GB of logs | Prod only (60 s) |

No NAT gateway is created. Check current prices on the AWS pricing pages before budgeting.
