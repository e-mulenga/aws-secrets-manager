# Landing Zone integration

The stack reads the Landing Zone through `terraform_remote_state` (`landing_zone.tf`) and refuses to plan unless `contract_schema_version` is `"2"`.

| Landing Zone output | Used for |
|---|---|
| `contract_schema_version` | Precondition |
| `af_south_1.vpc_id`, `vpc_cidr_block` | Security groups, endpoint, egress rule to the endpoint |
| `af_south_1.private_subnet_ids` | Rotation Lambda and interface endpoint (at least two required) |
| `af_south_1.db_subnet_group` | RDS placement |
| `af_south_1.region` | Precondition: `primary_region` must match |
| `key_strategy`, `shared_kms_keys.rds.arn` (`.secrets.arn` if present) | Encryption choice |
| `monitoring_topic_arn` | Extra action on the rotation-error alarm |
| `vpc_interface_endpoints.af_south_1.service_names` | Skips the endpoint here if `secretsmanager` is already provided |

## Never created here

VPCs, subnets, route tables, internet or NAT gateways, DB subnet groups, KMS keys, the platform SNS topic, log buckets, GuardDuty, Security Hub, ECR repositories, state buckets and the GitHub OIDC provider. `tests/test_posture.py` fails if a matching `resource` block appears.

## Created here

The secret and its rotation, the rotation Lambda and its log group, the PostgreSQL instance, security groups, the Secrets Manager interface endpoint (only when the Landing Zone has none), IAM roles, an alerts topic, an EventBridge rule and one alarm.
