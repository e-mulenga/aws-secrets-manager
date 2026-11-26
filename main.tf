# ============================================================
# AWS Secrets Manager: database credentials with automatic rotation.
# Network, keys and the platform alerting topic come from the Landing Zone (landing_zone.tf).
# ============================================================

# One password for both the database and the initial secret version, so the first rotation can authenticate.
resource "random_password" "db" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}:?"
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
}

# ---- Private access to Secrets Manager ----------------------
# The Landing Zone has no NAT gateway and no interface endpoints. The rotation Lambda runs in private subnets, so it reaches
# Secrets Manager through this endpoint. Skipped automatically when the Landing Zone provides a secretsmanager endpoint.
resource "aws_security_group" "vpc_endpoint" {
  count       = local.create_secretsmanager_endpoint ? 1 : 0
  name        = "${local.name_prefix}-secretsmanager-endpoint"
  description = "HTTPS from the rotation Lambda to the Secrets Manager endpoint"
  vpc_id      = local.vpc_id

  tags = { Name = "${local.name_prefix}-secretsmanager-endpoint" }
}

resource "aws_vpc_security_group_ingress_rule" "endpoint_from_lambda" {
  count                        = local.create_secretsmanager_endpoint ? 1 : 0
  security_group_id            = aws_security_group.vpc_endpoint[0].id
  referenced_security_group_id = module.lambda.security_group_id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  description                  = "HTTPS from the rotation Lambda"
}

resource "aws_vpc_endpoint" "secretsmanager" {
  count               = local.create_secretsmanager_endpoint ? 1 : 0
  vpc_id              = local.vpc_id
  service_name        = "com.amazonaws.${var.primary_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = local.private_subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoint[0].id]
  private_dns_enabled = true

  tags = { Name = "${local.name_prefix}-secretsmanager-endpoint" }
}

# ---- Modules ------------------------------------------------
module "rds" {
  source = "./modules/rds"

  name_prefix                = local.name_prefix
  db_name                    = var.db_name
  db_username                = var.db_username
  db_password                = random_password.db.result
  db_instance_class          = var.db_instance_class
  db_engine_version          = var.db_engine_version
  db_allocated_storage       = var.db_allocated_storage
  db_subnet_group_name       = local.db_subnet_group_name
  vpc_id                     = local.vpc_id
  kms_key_arn                = local.rds_kms_key_arn
  allowed_security_group_ids = concat([module.lambda.security_group_id], var.db_client_security_group_ids)
  monitoring_role_arn        = module.iam.rds_monitoring_role_arn
  environment                = var.environment
  additional_tags            = var.additional_tags
}

module "secrets_manager" {
  source = "./modules/secrets_manager"

  secret_name          = var.secret_name
  kms_key_arn          = local.secret_kms_key_arn
  replica_kms_key_arn  = var.replica_kms_key_arn
  recovery_window_days = var.recovery_window_days
  rotation_days        = var.rotation_days
  rotation_lambda_arn  = module.lambda.rotation_lambda_arn
  enable_replication   = var.enable_cross_region_replication
  replica_region       = var.replica_region
  db_username          = var.db_username
  db_password          = random_password.db.result
  db_host              = module.rds.address
  db_port              = module.rds.port
  db_name              = var.db_name
  environment          = var.environment
  additional_tags      = var.additional_tags
}

module "iam" {
  source = "./modules/iam"

  name_prefix     = local.name_prefix
  secret_arn      = module.secrets_manager.secret_arn
  kms_key_arn     = local.secret_kms_key_arn
  account_id      = local.account_id
  region          = var.primary_region
  function_name   = "${local.name_prefix}-secret-rotation"
  additional_tags = var.additional_tags
}

module "lambda" {
  source = "./modules/lambda"

  name_prefix        = local.name_prefix
  function_name      = "${local.name_prefix}-secret-rotation"
  secret_arn         = module.secrets_manager.secret_arn
  package_dir        = "${path.root}/lambda/rotation"
  subnet_ids         = local.private_subnet_ids
  vpc_id             = local.vpc_id
  vpc_cidr_block     = local.vpc_cidr_block
  db_security_group  = module.rds.security_group_id
  execution_role     = module.iam.lambda_execution_role_arn
  log_retention_days = var.cloudwatch_retention_days
  environment        = var.environment
  additional_tags    = var.additional_tags
}

# ---- Alerting -----------------------------------------------
# The platform topic (Landing Zone) is in af-south-1, the same Region as these alarms. A dedicated topic carries the
# EventBridge rotation-failure events and the optional email subscription.
resource "aws_sns_topic" "alerts" {
  # checkov:skip=CKV_AWS_26: AWS-managed alias/aws/sns blocks EventBridge from publishing; a CMK needs a repo-owned key (docs/DECISIONS.md ADR-4). Messages carry the secret name and rotation state only, never secret values.
  count = var.enable_rotation_alarms ? 1 : 0
  name  = "${local.name_prefix}-secrets-alerts"
  tags  = { Name = "${local.name_prefix}-secrets-alerts" }
}

resource "aws_sns_topic_policy" "alerts" {
  count = var.enable_rotation_alarms ? 1 : 0
  arn   = aws_sns_topic.alerts[0].arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowEventBridge"
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alerts[0].arn
        Condition = { ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.rotation_failed[0].arn } }
      },
      {
        Sid       = "AllowCloudWatchAlarms"
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alerts[0].arn
        Condition = { StringEquals = { "aws:SourceAccount" = local.account_id } }
      }
    ]
  })
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.enable_rotation_alarms && var.alarm_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

# Secrets Manager writes RotationFailed as a service event through CloudTrail
# (https://docs.aws.amazon.com/secretsmanager/latest/userguide/cloudtrail_log_entries.html).
resource "aws_cloudwatch_event_rule" "rotation_failed" {
  count       = var.enable_rotation_alarms ? 1 : 0
  name        = "${local.name_prefix}-rotation-failed"
  description = "Secrets Manager reported a failed rotation"

  event_pattern = jsonencode({
    source        = ["aws.secretsmanager"]
    "detail-type" = ["AWS Service Event via CloudTrail"]
    detail = {
      eventSource = ["secretsmanager.amazonaws.com"]
      eventName   = ["RotationFailed"]
    }
  })
}

resource "aws_cloudwatch_event_target" "rotation_failed" {
  count = var.enable_rotation_alarms ? 1 : 0
  rule  = aws_cloudwatch_event_rule.rotation_failed[0].name
  arn   = aws_sns_topic.alerts[0].arn
}

resource "aws_cloudwatch_metric_alarm" "rotation_lambda_errors" {
  count               = var.enable_rotation_alarms ? 1 : 0
  alarm_name          = "${local.name_prefix}-rotation-lambda-errors"
  alarm_description   = "The rotation Lambda returned an error"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  dimensions          = { FunctionName = module.lambda.rotation_lambda_name }
  alarm_actions       = compact([aws_sns_topic.alerts[0].arn, local.monitoring_topic_arn])

  tags = { Name = "${local.name_prefix}-rotation-lambda-errors" }
}
