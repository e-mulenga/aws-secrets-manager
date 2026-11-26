# Issues resolved in this refactor

Scope: align the existing repository with the Landing Zone and the portfolio standards. The services (Secrets Manager, rotation Lambda, RDS PostgreSQL, IAM, CloudWatch, SNS, VPC endpoint) and the four-step rotation design are unchanged.

| # | Issue | Resolution |
|---|---|---|
| 1 | The stack created its own VPC, subnets, internet gateway and DB subnet group | Consumes the Landing Zone VPC, private subnets and database subnet group (ADR-2) |
| 2 | The stack created its own customer-managed key, which duplicates the Landing Zone key strategy | Removed; AWS-managed by default, optional CMK input (ADR-3) |
| 3 | The database and the secret each generated their own password, so the first rotation could not authenticate with the stored credentials | One `random_password` feeds both (ADR-6) |
| 4 | The first secret version held `placeholder-update-after-rds-deploy` as host | The real database address is written into the first version |
| 5 | The rotation package contained only `lambda_function.py`, so psycopg2 was not available; `deploy.sh` built a separate zip that Terraform did not use | `scripts/build-lambda.sh` builds the package Terraform zips (ADR-7); `deploy.sh` removed in favour of `scripts/tf.sh` |
| 6 | `ALTER USER` was built with an f-string | `psycopg2.sql` Identifier and Literal |
| 7 | The alarm watched a `RotationFailed` metric that Secrets Manager does not publish | EventBridge rule on the `RotationFailed` service event plus a Lambda `Errors` alarm (ADR-9) |
| 8 | Default Region was us-east-1 in Terraform, scripts, app and docs | af-south-1 primary, eu-west-1 replica, Region from variables or environment |
| 9 | Database ingress allowed a hardcoded 10.0.0.0/16; Lambda egress allowed everything | Security-group-to-security-group rules; Lambda egress limited to 5432 and 443 |
| 10 | RDS had `skip_final_snapshot = true` and no deletion protection in every environment | Prod: final snapshot, deletion protection, Multi-AZ, enhanced monitoring |
| 11 | A personal email address was the default alarm recipient | Optional `alarm_email`, empty by default; alarms also notify the Landing Zone platform topic |
| 12 | The Lambda role used `GetRandomPassword` and an all-resources log statement, and tracing lacked X-Ray permission | Scoped permissions; X-Ray statements added |
| 13 | An unused `replica` provider alias; provider pins Terraform 1.5 and AWS provider 5.x | Removed alias; Terraform >= 1.10, AWS provider >= 6.27 and < 7.0 |
| 14 | Local state and a hand-edited tfvars file | Partial S3 backend, `scripts/tf.sh`, shared `environments/common.tfvars` |
| 15 | No CI, tests or diagrams | `.github/workflows`, `tests/`, 8 diagrams, ADRs and documents |
| 16 | Docs claimed a multi-region KMS key is required for replication | Updated: replication works with AWS-managed keys; a CMK needs a key in the replica Region |
