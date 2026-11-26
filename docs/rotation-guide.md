# 🔄 Secret Rotation Guide

## The Four-Step Rotation Process

```
Step 1: createSecret  — new AWSPENDING version, old AWSCURRENT still active
Step 2: setSecret     — connect with AWSCURRENT, ALTER USER password to AWSPENDING value
Step 3: testSecret    — connect with AWSPENDING to verify it works
Step 4: finishSecret  — promote AWSPENDING to AWSCURRENT, old becomes AWSPREVIOUS
```

## Manual Rotation

```bash
aws secretsmanager rotate-secret --secret-id "rds/prod/db-credentials" --region af-south-1
aws logs tail --region af-south-1 /aws/lambda/<project_name>-<environment>-secret-rotation --follow
```

## Rollback Procedure

```bash
PREV=$(aws secretsmanager describe-secret --secret-id "rds/prod/db-credentials" \
  --region af-south-1 --query "VersionIdsToStages" --output json | python3 -c "
import json,sys
v=json.load(sys.stdin)
print(next(k for k,s in v.items() if 'AWSPREVIOUS' in s))")

CURR=$(aws secretsmanager describe-secret --secret-id "rds/prod/db-credentials" \
  --region af-south-1 --query "VersionIdsToStages" --output json | python3 -c "
import json,sys
v=json.load(sys.stdin)
print(next(k for k,s in v.items() if 'AWSCURRENT' in s))")

aws secretsmanager update-secret-version-stage \
  --secret-id "rds/prod/db-credentials" --region af-south-1 \
  --version-stage AWSCURRENT \
  --move-to-version-id "$PREV" \
  --remove-from-version-id "$CURR"
```

## Recommended Rotation Schedules

| Environment | Days |
|---|---|
| Production | 30 |
| Staging | 7 |
| Dev | 90 |
| PCI-DSS environments | ≤90 |

The first rotation does not run at apply time; run `scripts/test_rotation.sh` or wait for the schedule.
