# 🏗️ Architecture Documentation

## Component Overview

### 1. AWS Secrets Manager
Central secrets store. All credentials are stored as encrypted JSON
key-value pairs with full lifecycle management. Customer-managed KMS
key, 7-day recovery window, resource-based access policy.

### 2. KMS Customer-Managed Key (CMK)
Full control over key policy and access, automatic annual rotation,
multi-region key support for cross-region replication.

### 3. Secrets Manager Agent (Caching Layer)
```
Without Agent: App → API Call → SecretsManager (every request, ~50ms)
With Agent:    App → localhost:2773 → Cache → API (only on miss, <1ms)
```

### 4. Lambda Rotation Function
Stateless Python function triggered by Secrets Manager on schedule.
Runs inside the VPC, dedicated security group, least-privilege
execution role, SSL enforced for all DB connections.

### 5. VPC Endpoint for Secrets Manager
Private connectivity between the VPC and Secrets Manager — traffic
never leaves the AWS network.

### 6. Cross-Region Replication
Primary region is the source of truth (read/write). Replica region
provides read-only access for regional failover and low-latency reads.

## Compliance Mapping

| Control | Standard | Implementation |
|---|---|---|
| Secrets must not be hardcoded | PCI-DSS 6.3.2 | All secrets in Secrets Manager |
| Credentials rotated periodically | PCI-DSS 8.3.9 | Automated 30-day Lambda rotation |
| Encryption at rest | PCI-DSS 3.5 | KMS CMK with key rotation |
| Encryption in transit | PCI-DSS 4.2.1 | TLS 1.2+ for all connections |
| Access logging and monitoring | PCI-DSS 10.2 | CloudTrail + CloudWatch |
| Least privilege access | CIS AWS 1.16 | IAM resource-scoped policies |
| Network segmentation | CIS AWS 5.x | Private subnets + VPC endpoint |
