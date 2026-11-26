# Architecture decision records

## ADR-1: Run in af-south-1, no Ireland alias
Status: accepted (2026-11-25). Secrets Manager, Lambda, RDS, EventBridge, SNS, CloudWatch and VPC endpoints are offered in af-south-1 (docs/regional-availability.md), so nothing needs the Ireland alias. The replica in eu-west-1 is a property of the secret.

## ADR-2: Consume the Landing Zone network
Status: accepted. The VPC, subnets, internet gateway and security groups that the previous version created are replaced by the Landing Zone VPC, private subnets and database subnet group.

## ADR-3: AWS-managed keys by default, CMK by input
Status: accepted. The Landing Zone `key_strategy` is `aws-managed`; the previous version's own CMK is removed. A CMK can be supplied for prod (`secret_kms_key_arn`, `replica_kms_key_arn`). IAM adds KMS statements only when a key is set.

## ADR-4: Alerts topic without a customer key
Status: accepted. EventBridge cannot publish to a topic encrypted with `alias/aws/sns`. Messages contain the secret name and rotation state only. checkov CKV_AWS_26 is skipped with this reference.

## ADR-5: Keep a Secrets Manager interface endpoint here
Status: accepted. The Landing Zone has no NAT gateway and no interface endpoints, so a Lambda in private subnets cannot reach Secrets Manager without one. The endpoint is skipped automatically when the Landing Zone exports a `secretsmanager` endpoint.

## ADR-6: One password source
Status: accepted. The database and the first secret version are created from one `random_password`, so the first rotation can authenticate with the stored credentials.

## ADR-7: Build the Lambda package outside Terraform
Status: accepted. `scripts/build-lambda.sh` installs psycopg2 for `manylinux2014_x86_64`/Python 3.12 into `.build/rotation`; Terraform zips that directory. No zip files are committed.

## ADR-8: Rotation on schedule, not at apply
Status: accepted. `rotate_immediately = false`, so a slow network attachment cannot fail the first apply. `scripts/test_rotation.sh` runs the first rotation.

## ADR-9: Alert on events that exist
Status: accepted. The previous alarm used a `RotationFailed` CloudWatch metric that Secrets Manager does not publish. Failures are caught by an EventBridge rule on the `RotationFailed` service event and by a Lambda `Errors` alarm.
