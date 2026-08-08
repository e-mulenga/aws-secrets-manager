resource "aws_iam_role" "lambda_execution" {
  name        = "${var.project_name}-lambda-rotation-role"
  description = "Execution role for Secrets Manager rotation Lambda"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = { Service = "lambda.amazonaws.com" }
      }
    ]
  })
  tags = { Name = "${var.project_name}-lambda-role" }
}

resource "aws_iam_role_policy" "lambda_secrets" {
  name = "${var.project_name}-lambda-secrets-policy"
  role = aws_iam_role.lambda_execution.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Sid = "SecretsRotation"
        Effect = "Allow"
        Action = ["secretsmanager:DescribeSecret","secretsmanager:GetSecretValue","secretsmanager:PutSecretValue","secretsmanager:UpdateSecretVersionStage"]
        Resource = var.secret_arn },
      { Sid = "RandomPassword"
        Effect = "Allow"
        Action = "secretsmanager:GetRandomPassword"
        Resource = "*" },
      { Sid = "KMS"
        Effect = "Allow"
        Action = ["kms:Decrypt","kms:GenerateDataKey"]
        Resource = var.kms_key_arn != null ? [var.kms_key_arn] : ["*"] },
      { Sid = "Logs"
        Effect = "Allow"
        Action = ["logs:CreateLogGroup","logs:CreateLogStream","logs:PutLogEvents"]
        Resource = "arn:aws:logs:*:${var.account_id}:log-group:/aws/lambda/*" },
      { Sid = "VPC"
        Effect = "Allow"
        Action = ["ec2:CreateNetworkInterface","ec2:DeleteNetworkInterface","ec2:DescribeNetworkInterfaces"]
        Resource = "*" }
    ]
  })
}

resource "aws_iam_role" "application" {
  name        = "${var.project_name}-application-role"
  description = "IAM role for application to read secrets"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
  tags = { Name = "${var.project_name}-app-role" }
}

resource "aws_iam_role_policy" "application_secrets" {
  name = "${var.project_name}-app-secrets-policy"
  role = aws_iam_role.application.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Sid = "GetSecret"
        Effect = "Allow"
        Action = ["secretsmanager:GetSecretValue","secretsmanager:DescribeSecret"]
        Resource = var.secret_arn },
      { Sid = "KMSDecrypt"
        Effect = "Allow"
        Action = "kms:Decrypt"
        Resource = var.kms_key_arn != null ? [var.kms_key_arn] : ["*"] }
    ]
  })
}

resource "aws_iam_instance_profile" "application" {
  name = "${var.project_name}-instance-profile"
  role = aws_iam_role.application.name
  tags = { Name = "${var.project_name}-instance-profile" }
}

# IAM Role for RDS Enhanced Monitoring
resource "aws_iam_role" "rds_enhanced_monitoring" {
  name = "${var.project_name}-rds-enhanced-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })
}

# Attach AWS Managed Policy for Enhanced Monitoring
resource "aws_iam_role_policy_attachment" "rds_enhanced_monitoring" {
  role       = aws_iam_role.rds_enhanced_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}