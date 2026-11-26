# Regional availability

Checked on 2026-11-25 against the AWS General Reference endpoint pages. Cape Town (af-south-1) is the primary Region. A service missing there would run from Ireland (eu-west-1) through an `ireland` provider alias; every service used here is offered in Cape Town, so no alias is defined.

| Service | af-south-1 | eu-west-1 | Used for | Source |
|---|---|---|---|---|
| AWS Secrets Manager | Yes | Yes | Secret, rotation, replica in eu-west-1 | https://docs.aws.amazon.com/general/latest/gr/asm.html |
| Secret replication | Yes | Yes | Replica Region eu-west-1 | https://docs.aws.amazon.com/secretsmanager/latest/userguide/replicate-secrets.html |
| AWS Lambda, Amazon RDS, Amazon EventBridge, Amazon SNS, Amazon CloudWatch, VPC interface endpoints | Yes | Yes | Rotation function, database, alerting, private access | AWS General Reference pages for each service |

The replica in eu-west-1 is created by the secret's `replica` block (a Region name), not by a second provider. Re-check this table before adding a service.

## Consequences

- Landing Zone KMS keys are af-south-1 keys. A customer-managed key for the replica must be supplied separately in eu-west-1 (`replica_kms_key_arn`); otherwise the replica uses the AWS-managed `aws/secretsmanager` key in that Region.
- The Landing Zone platform SNS topic is in af-south-1, the same Region as the alarms, so alarms notify it directly.
- Landing Zone log buckets are in us-east-1 and are not used by this stack.
