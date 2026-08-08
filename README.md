# 🔐 AWS Secrets Manager — Production-Ready Secrets Management

[![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)](https://aws.amazon.com)
[![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://terraform.io)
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

```
┌────────────────────────────────────────────────────┐
│                PRIMARY REGION                      │
│  ┌───────────┐       ┌─────────────────────────┐   │
│  │  Web App  │ ───▶ │   AWS Secrets Manager    │  | 
│  │ + Agent   │       │  rds/prod/db-credentials │  │
│  │ (Cache)   │       └────────────┬─────────────┘  │
│  └─────┬─────┘                 │ Automated Rotation│
│        │                       ▼                   │
│        │                ┌──────────────┐           │
│        │                │  AWS Lambda  │           │
│        │                │  (Rotator)   │           │
│        │                └──────┬───────┘           │
│        ▼                       ▼                   │
│  ┌──────────────────────────────────────────┐      │
│  │        Amazon RDS (PostgreSQL)           │      │
│  │      Private Subnet — Encrypted          │      │
│  └──────────────────────────────────────────┘      │
│  📊 CloudTrail + CloudWatch + SNS Alerts           │
└──────────────────────┬─────────────────────────────┘
                       │ Cross-Region Replication
                       ▼
┌────────────────────────────────────────────────────┐
│                REPLICA REGION                      │
│   AWS Secrets Manager (read-only, auto-synced)     │
└────────────────────────────────────────────────────┘
```

---

## 📁 Project Structure

```
aws-secrets-manager/
├── README.md
├── .gitignore
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── versions.tf
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── secrets_manager/
│       ├── rds/
│       ├── lambda/
│       └── iam/
├── lambda/
│   ├── rotation/
│   │   ├── lambda_function.py
│   │   └── requirements.txt
│   └── agent/
│       └── agent_config.json
├── app/
│   └── app.py
├── scripts/
│   ├── deploy.sh
│   ├── test_rotation.sh
│   └── verify_replication.sh
└── docs/
    ├── architecture.md
    ├── rotation-guide.md
    └── troubleshooting.md
```

---

## 🔑 Key Components

**1. Secrets Manager** — Secrets stored as JSON key-value pairs with full lifecycle management (username, password, host, port, dbname).

**2. Secrets Manager Agent** — Caches secrets in memory (localhost:2773), reducing API calls by up to 99% and eliminating throttling under load.

**3. Automated Lambda Rotation** — Four-step lifecycle: `createSecret` → `setSecret` → `testSecret` → `finishSecret`, with zero downtime.

**4. Cross-Region Replication** — Primary region is source of truth; replica region provides DR and low-latency reads.

---

## 🚀 Deployment Guide

```bash
git clone https://github.com/e-mulenga/aws-secrets-manager.git
cd aws-secrets-manager/terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Package the Lambda function
cd ../lambda/rotation
pip install -r requirements.txt -t ./package
cd package && zip -r ../rotation_function.zip . && cd ..
zip -g rotation_function.zip lambda_function.py
mv rotation_function.zip ../../terraform/

# Deploy
cd ../../terraform
terraform init
terraform plan
terraform apply
```

Or use the one-click script:
```bash
cd scripts
chmod +x *.sh
./deploy.sh
```

---

## 🔐 Security Controls Implemented

| Control | Implementation | Compliance |
|---|---|---|
| Zero hardcoded credentials | All secrets in Secrets Manager | PCI-DSS 8.2 |
| Encryption at rest | AWS KMS CMK | PCI-DSS 3.4 |
| Encryption in transit | TLS 1.2+ enforced | PCI-DSS 4.1 |
| Automated rotation | Lambda — 30-day schedule | PCI-DSS 8.6 |
| Least privilege access | IAM resource-based policies | CIS AWS 1.x |
| Audit logging | CloudTrail + CloudWatch | PCI-DSS 10.x |
| Cross-region DR | Replication to secondary region | Business continuity |
| Secret versioning | AWSCURRENT / AWSPENDING / AWSPREVIOUS | Rollback capability |
| VPC endpoint | Private connectivity — no internet | Network security |

---

## 🔄 Testing Rotation

```bash
cd scripts
./test_rotation.sh
```

## 🌍 Verifying Replication

```bash
cd scripts
./verify_replication.sh
```

---

## 💰 Cost Estimate

| Resource | Monthly Cost |
|---|---|
| AWS Secrets Manager (per secret) | $0.40 |
| API calls (10,000/month) | $0.05 |
| Lambda rotation (monthly) | ~$0.00 (free tier) |
| CloudWatch Logs | ~$0.50 |
| KMS CMK | $1.00 |
| **Total** | **~$2.00/month** |

---

## 📚 Key Takeaways

- ✅ **Zero hardcoded credentials** — all secrets retrieved dynamically
- ✅ **Automated rotation** — reduced security risk without operational overhead
- ✅ **Performance optimised** — caching agent reduces API calls by up to 99%
- ✅ **Disaster recovery ready** — cross-region replication ensures availability
- ✅ **Compliance-ready** — full audit trail via CloudTrail and CloudWatch

---

## 🧹 Teardown

```bash
cd terraform
terraform destroy
```

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer
- 🌐 [![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- 💻 [![GitHub Profile](https://img.shields.io/badge/GitHub-e--mulenga-181717?style=flat&logo=github)](https://github.com/e-mulenga)