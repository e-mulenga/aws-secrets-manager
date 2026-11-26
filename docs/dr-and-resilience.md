# Disaster recovery and resilience

| Item | RTO | RPO | Method |
|---|---|---|---|
| Secret (Region loss) | 1 hour | Seconds (replication is automatic) | Promote the eu-west-1 replica to a standalone secret, point applications at it |
| Database | 2 hours | 5 minutes (RDS point-in-time restore) | Restore from the latest snapshot or point in time into the Landing Zone database subnet group |
| Rotation Lambda and alarms | 1 hour | 0 (code-defined) | `scripts/tf.sh <env> apply` |
| Single-AZ failure | Prod: automatic (Multi-AZ). Dev/test: restore | Prod 0 | `multi_az` is true in prod |

## Promote the replica

```bash
aws secretsmanager stop-replication-to-replica --secret-id <secret-name> --region eu-west-1
```

After promotion the secret is independent: re-enable rotation there with a rotation Lambda in eu-west-1 (an optional follow-up, see docs/roadmap.md) and update applications. Rotation of the primary stops mattering once it is lost.

## Rollback of a bad rotation

See docs/rotation-guide.md (move the AWSPREVIOUS version back to AWSCURRENT).

Failure drills are listed in docs/testing-strategy.md.
