# 🔧 Troubleshooting Guide

## Rotation Lambda fails with "Access Denied"
```bash
aws iam get-role-policy --role-name <project_name>-<environment>-lambda-rotation-role \
  --policy-name <project_name>-<environment>-lambda-secrets-policy
```

## "Invalid AWSPENDING secret" during rotation
```bash
aws secretsmanager cancel-rotate-secret --secret-id "rds/prod/db-credentials"
aws secretsmanager rotate-secret --secret-id "rds/prod/db-credentials"
```

## Cross-region replication shows "Failed"
With AWS-managed keys replication needs nothing extra. If the secret uses a customer-managed key, the replica needs a key in the replica Region (`replica_kms_key_arn`) that Secrets Manager may use.
```bash
aws secretsmanager describe-secret --secret-id "rds/prod/db-credentials" --region af-south-1 --query "ReplicationStatus"
```

## Application cannot retrieve secret (403 Forbidden)
```bash
aws secretsmanager get-resource-policy --secret-id "rds/prod/db-credentials"
aws iam simulate-principal-policy \
  --policy-source-arn "arn:aws:iam::ACCOUNT:role/<project_name>-<environment>-application-role" \
  --action-names "secretsmanager:GetSecretValue" \
  --resource-arns "arn:aws:secretsmanager:REGION:ACCOUNT:secret:rds/prod/db-credentials-*"
```

## RDS connection refused during rotation
The database security group must allow 5432 from the Lambda security group, and the Lambda security group must allow 5432 out to the database security group. Both rules are created by this stack.

## Rotation Lambda times out calling Secrets Manager
The Landing Zone has no NAT gateway. The Lambda reaches Secrets Manager through the interface endpoint (private DNS on, 443 from the Lambda security group). If `create_secretsmanager_endpoint` is false and the Landing Zone does not export a `secretsmanager` endpoint, rotation cannot reach the API.

## Import error: No module named psycopg2
The package was not built. Run `scripts/build-lambda.sh` and apply again (`scripts/tf.sh` builds it when `.build/rotation` is missing).

## Useful Debug Commands
```bash
aws logs tail --region af-south-1 /aws/lambda/<project_name>-<environment>-secret-rotation --follow
aws secretsmanager list-secret-version-ids --secret-id "rds/prod/db-credentials"
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=ResourceName,AttributeValue=rds/prod/db-credentials
```
