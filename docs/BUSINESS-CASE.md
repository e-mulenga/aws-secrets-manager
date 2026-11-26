# Business case: secure secrets management

## Problem
Database passwords sit in configuration files, environment variables and chat history. They are rarely rotated, hard to audit, and a leak means a manual scramble.

## Solution
Applications read database credentials from AWS Secrets Manager at runtime. A rotation function changes the password every 30 days without downtime for the application. The secret is replicated to a second Region, access is scoped to one role, and failures raise an alert.

## Value

| Outcome | Measure |
|---|---|
| No credentials in code or config | Findings from secret scanning |
| Shorter exposure window | Maximum credential age equals the rotation period |
| Audit evidence | CloudTrail records every read and every rotation |
| Faster recovery | Replica ready in a second Region |
| Lower platform cost | Reuses the Landing Zone network, keys and alerting |

## Cost
Pay-per-use: per secret, per API call, the database, and the interface endpoint (docs/finops-and-kms.md). No NAT gateway.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Rotation breaks an application | Applications use the Secrets Manager agent cache with a short TTL; rollback procedure in docs/rotation-guide.md |
| Rotation fails unnoticed | EventBridge rule and Lambda error alarm |
| Cross-Region data transfer cost or residency | Replication is optional and per Region |
