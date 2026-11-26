# Roles and permissions

| Role | Trusted by | Can | Cannot |
|---|---|---|---|
| Rotation Lambda role | `lambda.amazonaws.com` | Describe, read, write and stage-move the one secret; write its own log group; manage network interfaces for VPC attachment; X-Ray segments; `kms:*` for the CMK only when one is set | Read other secrets, create IAM, reach the internet |
| Application role | `ec2.amazonaws.com` | Read the one secret | Write or rotate it |
| RDS monitoring role | `monitoring.rds.amazonaws.com` | AWS-managed enhanced monitoring policy | Anything else |

Network rules: the database accepts PostgreSQL only from the rotation Lambda security group and from the security groups listed in `db_client_security_group_ids`. The Lambda security group may reach only the database (5432) and the VPC (443, the endpoint). The endpoint accepts 443 from the Lambda security group only.

Removed in this refactor: the `GetRandomPassword` permission (the handler generates its own password), the all-resources log statement, and the unconditional `kms:*` on a key that no longer exists.
