# 🏗️ Architecture Documentation

## Component Overview

### 1. AWS Secrets Manager
Central secrets store. All credentials are stored as encrypted JSON
key-value pairs with full lifecycle management. Encrypted with the AWS-managed
key (or a customer-managed key where governance requires it), 7-day recovery window.

### 2. Encryption keys
Dev/Test use AWS-managed keys. Prod uses a customer-managed key where governance requires it, following the Landing Zone `key_strategy`. See [finops-and-kms.md](finops-and-kms.md).

### 3. Secrets Manager Agent (Caching Layer)
```
Without Agent: App → API Call → SecretsManager (every request, ~50ms)
With Agent:    App → localhost:2773 → Cache → API (only on miss, <1ms)
```

### 4. Lambda Rotation Function
Stateless Python 3.12 function triggered by Secrets Manager on schedule.
Runs in the Landing Zone private subnets, dedicated security group (egress to the
database and the endpoint only), least-privilege execution role, SSL enforced for all DB connections.

### 5. VPC Endpoint for Secrets Manager
Private connectivity between the Landing Zone VPC and Secrets Manager. The Landing Zone has no NAT gateway or endpoints, so this stack creates the endpoint unless the Landing Zone already provides one.

### 6. Cross-Region Replication
Primary region (af-south-1) is the source of truth (read/write). The replica Region (eu-west-1)
provides read-only access for regional failover and low-latency reads.

## Compliance Mapping

| Control | Standard | Implementation |
|---|---|---|
| Secrets must not be hardcoded | PCI-DSS 6.3.2 | All secrets in Secrets Manager |
| Credentials rotated periodically | PCI-DSS 8.3.9 | Automated 30-day Lambda rotation |
| Encryption at rest | PCI-DSS 3.5 | AWS-managed keys; CMK where governance requires |
| Encryption in transit | PCI-DSS 4.2.1 | TLS 1.2+ for all connections |
| Access logging and monitoring | PCI-DSS 10.2 | CloudTrail + CloudWatch |
| Least privilege access | CIS AWS 1.16 | IAM resource-scoped policies |
| Network segmentation | CIS AWS 5.x | Landing Zone private subnets, security-group rules, VPC endpoint |

Diagrams: `architecture/diagrams/`. Network, keys and alerting come from the Landing Zone: [landing-zone-integration.md](landing-zone-integration.md).
