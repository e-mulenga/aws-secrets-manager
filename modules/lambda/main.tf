data "aws_vpc" "selected" {
  id = var.vpc_id
}

# Rotation Lambda. The package (handler plus psycopg2) is built by scripts/build-lambda.sh into .build/rotation.

resource "aws_security_group" "lambda" {
  name        = "${var.name_prefix}-lambda-rotation"
  description = "Rotation Lambda: PostgreSQL out to the database, HTTPS out to the VPC endpoint"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name_prefix}-lambda-rotation" }
}

resource "aws_vpc_security_group_egress_rule" "to_database" {
  security_group_id            = aws_security_group.lambda.id
  referenced_security_group_id = var.db_security_group
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "PostgreSQL to the database"
}

resource "aws_vpc_security_group_egress_rule" "to_endpoint" {
  security_group_id = aws_security_group.lambda.id
  cidr_ipv4         = data.aws_vpc.selected.cidr_block
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS to the Secrets Manager endpoint inside the VPC"
}

data "archive_file" "rotation" {
  type        = "zip"
  source_dir  = var.package_dir # e.g., "${path.root}/lambda/rotation"
  output_path = "${path.root}/lambda/rotation.zip"
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days
  tags              = { Name = "${var.name_prefix}-lambda-logs" }
}

resource "aws_lambda_function" "rotation" {
  function_name    = var.function_name
  filename         = data.archive_file.rotation.output_path
  source_code_hash = data.archive_file.rotation.output_base64sha256
  role             = var.execution_role
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.12"
  timeout          = 60

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [aws_security_group.lambda.id]
  }

  tracing_config {
    mode = "Active"
  }

  tags = { Name = "${var.name_prefix}-rotation-lambda", Environment = var.environment }

  depends_on = [aws_cloudwatch_log_group.lambda]
}

resource "aws_lambda_permission" "secretsmanager" {
  statement_id   = "AllowSecretsManagerInvocation"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.rotation.function_name
  principal      = "secretsmanager.amazonaws.com"
  source_arn     = var.secret_arn
  source_account = data.aws_caller_identity.current.account_id
}

data "aws_caller_identity" "current" {}
