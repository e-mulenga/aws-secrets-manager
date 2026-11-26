# 🔐 AWS Secrets Manager — Production-Ready Secrets Management

[![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)](https://aws.amazon.com)
[![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://terraform.io)
[![CI](https://github.com/e-mulenga/aws-secrets-manager/actions/workflows/ci.yml/badge.svg)](https://github.com/e-mulenga/aws-secrets-manager/actions/workflows/ci.yml)
[![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://python.org)

> A production-ready AWS Secrets Manager implementation — eliminating hardcoded credentials, enabling automated rotation, implementing secret caching for performance, and configuring cross-region replication for disaster recovery.

---

## 🎯 Business Problem Solved

| Problem | Without Secrets Manager | With This Solution |
|---|---|---|
| Hardcoded credentials | DB passwords in source code | Zero credentials in code |
| Credential rotation | Manual, infrequent, risky | Automated Lambda rotation |
| Performance overhead | API call per secret retrieval | In-memory caching agent |
| Disaster recovery | Secrets in one region only | Cross-region replication |
| Audit visibility | No visibility into access | CloudTrail + CloudWatch |

---

## 🏗️ Architecture

![Executive view](architecture/diagrams/executive-architecture.png)

![Landing Zone integration](architecture/diagrams/landing-zone-integration.png)

![Rotation](architecture/diagrams/rotation-flow.png)

![Private access without NAT](architecture/diagrams/network-private-access.png)

Four more diagrams are in `architecture/diagrams/`: replication and recovery, IAM trust, monitoring and alerting, and the threat model.

**Landing Zone:** the VPC, private subnets, database subnet group, key strategy and platform alerts topic are consumed through remote state and never recreated ([docs/landing-zone-integration.md](docs/landing-zone-integration.md)).

**Regions:** every service used here is offered in af-south-1, so the stack runs in Cape Town and replicates the secret to eu-west-1. Sources and check date: [docs/regional-availability.md](docs/regional-availability.md).

**FinOps and encryption:** Dev/Test use AWS-managed keys. Prod uses a CMK where governance requires it, following the Landing Zone `key_strategy`. Details: [docs/finops-and-kms.md](docs/finops-and-kms.md).

---

## 📁 Project Structure

```
aws-secrets-manager/
├── provider.tf                  # terraform{} block + provider (no versions.tf)
├── landing_zone.tf              # Landing Zone remote state, contract precondition
├── main.tf  variables.tf  outputs.tf
├── modules/{secrets_manager,rds,lambda,iam}/
├── lambda/rotation/             # lambda_function.py, requirements.txt
├── lambda/agent/agent_config.json
├── app/app.py                   # sample application
├── environments/                # common.tfvars + {dev,test,prod}/ examples
├── scripts/                     # tf.sh, build-lambda.sh, test_rotation.sh, verify_replication.sh, generate-diagrams.py
├── tests/                       # handler and posture tests
├── architecture/diagrams/       # 8 diagrams
├── docs/                        # ADRs, threat model, RTO/RPO, FinOps, business case, migration
└── .github/workflows/           # ci.yml, security.yml
```

---

## 🔑 Key Components

**1. Secrets Manager** — Secrets stored as JSON key-value pairs with full lifecycle management (username, password, host, port, dbname).

**2. Secrets Manager Agent** — Caches secrets in memory (localhost:2773), reducing API calls by up to 99% and eliminating throttling under load.

**3. Automated Lambda Rotation** — Four-step lifecycle: `createSecret` → `setSecret` → `testSecret` → `finishSecret`, with zero downtime.

**4. Cross-Region Replication** — af-south-1 is the source of truth; the eu-west-1 replica provides DR and low-latency reads.

---

## 🚀 Deployment Guide

Deploy the Landing Zone first. Upgrading from the previous version: read [docs/MIGRATION.md](docs/MIGRATION.md).

```bash
cp environments/dev/backend.hcl.example environments/dev/backend.hcl            # Landing Zone state bucket
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars    # identity and Landing Zone state location

scripts/tf.sh dev init
scripts/tf.sh dev plan      # builds the rotation package (psycopg2) first when .build/rotation is missing
scripts/tf.sh dev apply
```

Requirements: Terraform >= 1.10, python3 with pip (package build), AWS CLI. Shared settings live in `environments/common.tfvars`.

---

## 🔐 Security Controls Implemented

| Control | Implementation | Compliance |
|---|---|---|
| Zero hardcoded credentials | All secrets in Secrets Manager | PCI-DSS 8.2 |
| Encryption at rest | AWS-managed keys; CMK where governance requires | PCI-DSS 3.4 |
| Encryption in transit | TLS 1.2+ enforced | PCI-DSS 4.1 |
| Automated rotation | Lambda — 30-day schedule | PCI-DSS 8.6 |
| Least privilege access | IAM scoped to one secret; security-group-to-security-group database access | CIS AWS 1.x |
| Audit logging | CloudTrail + CloudWatch | PCI-DSS 10.x |
| Cross-region DR | Replication to secondary region | Business continuity |
| Secret versioning | AWSCURRENT / AWSPENDING / AWSPREVIOUS | Rollback capability |
| VPC endpoint | Private connectivity (no NAT gateway in the Landing Zone) | Network security |
| Alerting | EventBridge `RotationFailed` rule and Lambda error alarm | Monitoring |

---

## 🔄 Testing Rotation

```bash
bash scripts/test_rotation.sh
```

## 🌍 Verifying Replication

```bash
bash scripts/verify_replication.sh
```

---

## 💰 Cost

Pay-per-use: per secret per month (the replica counts as a second secret), per API call, the database instance, and the Secrets Manager interface endpoint (skipped when the Landing Zone provides one). No NAT gateway, no always-on compute besides the database. Drivers, guards and the encryption statement: [docs/finops-and-kms.md](docs/finops-and-kms.md). Check current prices on the AWS pricing pages.

---

## 📚 Key Takeaways

- ✅ **Zero hardcoded credentials** — all secrets retrieved dynamically
- ✅ **Automated rotation** — reduced security risk without operational overhead
- ✅ **Performance optimised** — caching agent reduces API calls by up to 99%
- ✅ **Disaster recovery ready** — cross-region replication ensures availability
- ✅ **Compliance-ready** — full audit trail via CloudTrail and CloudWatch

---

## 📖 Documentation

[Business case](docs/BUSINESS-CASE.md) · [Issues resolved](docs/ISSUES-RESOLVED.md) · [Migration](docs/MIGRATION.md) · [Decisions](docs/DECISIONS.md) · [Regional availability](docs/regional-availability.md) · [Landing Zone integration](docs/landing-zone-integration.md) · [FinOps and encryption](docs/finops-and-kms.md) · [Roles](docs/rbac.md) · [Threat model](docs/threat-model.md) · [DR and RTO/RPO](docs/dr-and-resilience.md) · [Testing](docs/testing-strategy.md) · [Roadmap](docs/roadmap.md) · [Architecture](docs/architecture.md) · [Rotation guide](docs/rotation-guide.md) · [Troubleshooting](docs/troubleshooting.md)

---

## 🧹 Teardown

```bash
scripts/tf.sh dev destroy
```

---

## Author

**Emmanuel Mulenga** — Multi-Cloud Engineer
- 🌐 [![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- 💻 [![GitHub Profile](https://img.shields.io/badge/GitHub-e--mulenga-181717?style=flat&logo=github)](https://github.com/e-mulenga)

---