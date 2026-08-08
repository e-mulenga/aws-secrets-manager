# 🔧 Troubleshooting Guide

## Rotation Lambda fails with "Access Denied"
```bash
aws iam get-role-policy --role-name secrets-mgr-lambda-rotation-role \
  --policy-name secrets-mgr-lambda-secrets-policy
```

## "Invalid AWSPENDING secret" during rotation
```bash
aws secretsmanager cancel-rotate-secret --secret-id "rds/prod/db-credentials"
aws secretsmanager rotate-secret --secret-id "rds/prod/db-credentials"
```

## Cross-region replication shows "Failed"
The KMS key must be multi-region (`multi_region = true`). Standard
regional keys cannot be used for cross-region replication.
```bash
aws kms describe-key --key-id alias/secrets-mgr-secrets --query "KeyMetadata.MultiRegion"
```

## Application cannot retrieve secret (403 Forbidden)
```bash
aws secretsmanager get-resource-policy --secret-id "rds/prod/db-credentials"
aws iam simulate-principal-policy \
  --policy-source-arn "arn:aws:iam::ACCOUNT:role/secrets-mgr-application-role" \
  --action-names "secretsmanager:GetSecretValue" \
  --resource-arns "arn:aws:secretsmanager:REGION:ACCOUNT:secret:rds/prod/db-credentials-*"
```

## RDS connection refused during rotation
Ensure the Lambda security group has an inbound rule on the RDS
security group for port 5432.

## Useful Debug Commands
```bash
aws logs tail /aws/lambda/secrets-mgr-secret-rotation --follow
aws secretsmanager list-secret-version-ids --secret-id "rds/prod/db-credentials"
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=ResourceName,AttributeValue=rds/prod/db-credentials
```
