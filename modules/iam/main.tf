locals {
  kms_statements = var.kms_key_arn == null ? [] : [{
    Sid      = "KMS"
    Effect   = "Allow"
    Action   = ["kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
    Resource = [var.kms_key_arn]
  }]
}

# ---- Rotation Lambda role -----------------------------------
resource "aws_iam_role" "lambda_execution" {
  name        = "${var.name_prefix}-lambda-rotation-role"
  description = "Execution role for the Secrets Manager rotation Lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })

  tags = merge({ Name = "${var.name_prefix}-lambda-role" }, var.additional_tags)
}

resource "aws_iam_role_policy" "lambda_secrets" {
  name = "${var.name_prefix}-lambda-secrets-policy"
  role = aws_iam_role.lambda_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid    = "SecretsRotation"
        Effect = "Allow"
        Action = [
          "secretsmanager:DescribeSecret", "secretsmanager:GetSecretValue",
          "secretsmanager:PutSecretValue", "secretsmanager:UpdateSecretVersionStage"
        ]
        Resource = var.secret_arn
      },
      {
        Sid      = "Logs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:${var.account_id}:log-group:/aws/lambda/${var.function_name}:*"
      },
      {
        # Network interface actions do not support resource-level restrictions.
        Sid      = "VPC"
        Effect   = "Allow"
        Action   = ["ec2:CreateNetworkInterface", "ec2:DeleteNetworkInterface", "ec2:DescribeNetworkInterfaces"]
        Resource = "*"
      },
      {
        Sid      = "XRay"
        Effect   = "Allow"
        Action   = ["xray:PutTraceSegments", "xray:PutTelemetryRecords"]
        Resource = "*"
      }
    ], local.kms_statements)
  })
}

# ---- Application role ---------------------------------------
resource "aws_iam_role" "application" {
  name        = "${var.name_prefix}-application-role"
  description = "Role for an application that reads the database secret"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = merge({ Name = "${var.name_prefix}-app-role" }, var.additional_tags)
}

resource "aws_iam_role_policy" "application_secrets" {
  name = "${var.name_prefix}-app-secrets-policy"
  role = aws_iam_role.application.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Sid      = "GetSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = var.secret_arn
      }
      ], var.kms_key_arn == null ? [] : [{
        Sid      = "KMSDecrypt"
        Effect   = "Allow"
        Action   = "kms:Decrypt"
        Resource = [var.kms_key_arn]
    }])
  })
}

resource "aws_iam_instance_profile" "application" {
  name = "${var.name_prefix}-instance-profile"
  role = aws_iam_role.application.name
  tags = merge({ Name = "${var.name_prefix}-instance-profile" }, var.additional_tags)
}

# ---- RDS enhanced monitoring role ---------------------------
resource "aws_iam_role" "rds_enhanced_monitoring" {
  name = "${var.name_prefix}-rds-enhanced-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
    }]
  })

  tags = merge({ Name = "${var.name_prefix}-rds-monitoring-role" }, var.additional_tags)
}

resource "aws_iam_role_policy_attachment" "rds_enhanced_monitoring" {
  role       = aws_iam_role.rds_enhanced_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}
