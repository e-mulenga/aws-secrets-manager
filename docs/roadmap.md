# Roadmap

| Item | Why | Trigger |
|---|---|---|
| Verify the PostgreSQL server certificate (`sslmode=verify-full` with the RDS CA bundle) | Stronger in-transit protection | Next minor release |
| Multi-user (alternating users) rotation | No window where a stale credential fails | Applications that hold long-lived connections |
| Rotation Lambda in eu-west-1 for the replica | Faster recovery after promotion | DR requirement tightened |
| Repo-owned CMK for prod | Where governance requires and the Landing Zone exports none | Governance requirement |
| Resource policy on the secret | Deny access outside the VPC endpoint | Interface endpoint in place for all clients |
| Additional secret types (API keys, third-party tokens) | Reuse the module | Second secret onboarded |
