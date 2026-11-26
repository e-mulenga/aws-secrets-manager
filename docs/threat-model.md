# Threat model

![Trust boundaries](../architecture/diagrams/threat-model.png)

| # | Threat | Control | Residual risk |
|---|---|---|---|
| 1 | Hardcoded or long-lived database password | Secret rotated every `rotation_days`; applications read it at runtime | An application that caches the password beyond its rotation |
| 2 | Compromised application reads other secrets | Application role scoped to one secret ARN | A compromised app can read that one secret |
| 3 | Direct database access from the network | Private subnets, SG-to-SG rules, no public access | Misconfigured application security groups |
| 4 | SQL injection through the rotation handler | `psycopg2.sql` Identifier and Literal for user and password | None known |
| 5 | Rotation fails silently | EventBridge `RotationFailed` rule and Lambda error alarm | Email delivery is best effort |
| 6 | Secret lost with a Region | Replica in eu-west-1 | Replica promotion is a manual step |
| 7 | Accidental database deletion | Prod: deletion protection and final snapshot; backups 7 days | Dev and test skip final snapshots |
| 8 | Credential exposure in logs | The handler logs step names and the secret ARN, never values | Verbose debugging added later |
| 9 | Interception in transit | TLS to Secrets Manager; `sslmode=require` to PostgreSQL | `require` does not verify the server certificate (roadmap) |
| 10 | Stolen CMK access | Key policy and IAM scoped to this secret | Depends on the supplied key policy |
