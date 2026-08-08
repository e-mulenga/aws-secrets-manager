# ═══════════════════════════════════════════════════════════════
# main.tf — Root Module
# AWS Secrets Manager Production Implementation
# Author: Emmanuel Mulenga | github.com/e-mulenga/aws-secrets-manager
# ═══════════════════════════════════════════════════════════════

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = { Name = "${var.project_name}-vpc" }
}

resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]
  tags = { Name = "${var.project_name}-private-${count.index + 1}", Type = "Private" }
}

resource "aws_subnet" "public" {
  count             = length(var.public_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]
  tags = { Name = "${var.project_name}-public-${count.index + 1}", Type = "Public" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project_name}-igw" }
}

# ── VPC Endpoint for Secrets Manager (private access) ─────────

resource "aws_security_group" "vpc_endpoint" {
  name        = "${var.project_name}-vpc-endpoint-sg"
  description = "Security group for Secrets Manager VPC endpoint"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "${var.project_name}-vpc-endpoint-sg" }
}

resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.vpc_endpoint.id]
  private_dns_enabled = true
  tags = { Name = "${var.project_name}-secretsmanager-endpoint" }
}

# ── KMS Customer-Managed Key ──────────────────────────────────

resource "aws_kms_key" "secrets" {
  count                   = var.create_kms_key ? 1 : 0
  description             = "KMS CMK for Secrets Manager — ${var.project_name}"
  deletion_window_in_days = var.kms_key_deletion_days
  enable_key_rotation     = true
  multi_region            = var.enable_cross_region_replication

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableRootAccess"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowSecretsManager"
        Effect    = "Allow"
        Principal = { Service = "secretsmanager.amazonaws.com" }
        Action    = ["kms:Decrypt", "kms:GenerateDataKey", "kms:CreateGrant"]
        Resource  = "*"
      }
    ]
  })
  tags = { Name = "${var.project_name}-kms-key" }
}

resource "aws_kms_alias" "secrets" {
  count         = var.create_kms_key ? 1 : 0
  name          = "alias/${var.project_name}-secrets"
  target_key_id = aws_kms_key.secrets[0].key_id
}

# ── Modules ────────────────────────────────────────────────────

module "secrets_manager" {
  source                          = "./modules/secrets_manager"
  secret_name                     = var.secret_name
  kms_key_arn                     = var.create_kms_key ? aws_kms_key.secrets[0].arn : null
  recovery_window_days            = var.recovery_window_days
  rotation_days                   = var.rotation_days
  rotation_lambda_arn             = module.lambda.rotation_lambda_arn
  enable_cross_region_replication = var.enable_cross_region_replication
  replica_region                  = var.replica_region
  environment                     = var.environment
  project_name                    = var.project_name
  additional_tags                 = var.additional_tags
}

module "rds" {
  source               = "./modules/rds"
  db_name              = var.db_name
  db_username          = var.db_username
  db_instance_class    = var.db_instance_class
  db_engine_version    = var.db_engine_version
  db_allocated_storage = var.db_allocated_storage
  subnet_ids           = aws_subnet.private[*].id
  vpc_id               = aws_vpc.main.id
  kms_key_arn          = var.create_kms_key ? aws_kms_key.secrets[0].arn : null
  monitoring_role_arn = var.monitoring_role_arn
  environment          = var.environment
  project_name         = var.project_name
  additional_tags      = var.additional_tags
}

module "iam" {
  source          = "./modules/iam"
  secret_arn      = module.secrets_manager.secret_arn
  kms_key_arn     = var.create_kms_key ? aws_kms_key.secrets[0].arn : null
  account_id      = data.aws_caller_identity.current.account_id
  environment     = var.environment
  project_name    = var.project_name
  additional_tags = var.additional_tags
}

module "lambda" {
  source          = "./modules/lambda"
  secret_arn      = module.secrets_manager.secret_arn
  kms_key_arn     = var.create_kms_key ? aws_kms_key.secrets[0].arn : null
  rds_endpoint    = module.rds.rds_endpoint
  subnet_ids      = aws_subnet.private[*].id
  vpc_id          = aws_vpc.main.id
  execution_role  = module.iam.lambda_execution_role_arn
  environment     = var.environment
  project_name    = var.project_name
  additional_tags = var.additional_tags
}

# ── CloudWatch Monitoring ─────────────────────────────────────

resource "aws_cloudwatch_log_group" "secrets_audit" {
  name              = "/aws/secretsmanager/${var.project_name}"
  retention_in_days = var.cloudwatch_retention_days
  tags = { Name = "${var.project_name}-secrets-audit" }
}

resource "aws_sns_topic" "alerts" {
  count = var.enable_rotation_alarms ? 1 : 0
  name  = "${var.project_name}-secrets-alerts"
  tags  = { Name = "${var.project_name}-alerts" }
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.enable_rotation_alarms ? 1 : 0
  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "rotation_failed" {
  count               = var.enable_rotation_alarms ? 1 : 0
  alarm_name          = "${var.project_name}-rotation-failed"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods   = 1
  metric_name          = "RotationFailed"
  namespace            = "AWS/SecretsManager"
  period               = 300
  statistic            = "Sum"
  threshold            = 1
  alarm_description    = "Alert when secret rotation fails"
  alarm_actions        = [aws_sns_topic.alerts[0].arn]
  dimensions            = { SecretId = module.secrets_manager.secret_arn }
  tags = { Name = "${var.project_name}-rotation-failed-alarm" }
}
