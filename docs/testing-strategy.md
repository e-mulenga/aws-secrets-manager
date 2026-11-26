# Testing strategy

| Layer | What | Where |
|---|---|---|
| Static | `terraform fmt -check`, `terraform validate` (no backend, no credentials) | `.github/workflows/ci.yml` |
| Policy as code | tfsec, checkov, trivy (filesystem), gitleaks, bandit (scripts, handler, app) | `.github/workflows/security.yml` |
| Unit: handler | Quoting of user and password in `ALTER USER`, SSL and integer port on connect, rotation-must-be-enabled, unknown step rejected, finishSecret stage move, password complexity | `tests/test_rotation.py` |
| Unit: posture | No Landing Zone resources recreated, single shared password, no placeholder host, no invented metric alarm, no account IDs or personal defaults, no hardcoded us-east-1, package built not committed | `tests/test_posture.py` |
| Scripts | `bash -n` on every shell script | CI |
| End to end | `scripts/test_rotation.sh` (rotate and poll to the new AWSCURRENT), `scripts/verify_replication.sh` (primary and replica match) | per environment |
| Drills | Stop the database and rotate (alarm must fire); revoke the Lambda's `PutSecretValue` (RotationFailed event must reach the topic); promote the replica in a test account | quarterly |

Run locally: `pip install -r lambda/rotation/requirements-dev.txt && python3 -I -m unittest discover -s tests`.
