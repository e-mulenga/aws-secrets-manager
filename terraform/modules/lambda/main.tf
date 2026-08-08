data "aws_region" "current" {}

resource "aws_security_group" "lambda" {
  name        = "${var.project_name}-lambda-rotation-sg"
  description = "Security group for rotation Lambda"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Outbound to RDS and Secrets Manager"
  }

  tags = { Name = "${var.project_name}-lambda-sg" }
}

data "archive_file" "rotation" {
  type        = "zip"
  source_file = "${path.root}/../lambda/rotation/lambda_function.py"
  output_path = "${path.module}/rotation.zip"
}

resource "aws_lambda_function" "rotation" {
  filename         = data.archive_file.rotation.output_path
  function_name    = "${var.project_name}-secret-rotation"
  role             = var.execution_role
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.11"
  timeout          = 30
  source_code_hash = data.archive_file.rotation.output_base64sha256

  environment {
    variables = {
      SECRETS_MANAGER_ENDPOINT = "https://secretsmanager.${data.aws_region.current.name}.amazonaws.com"
      RDS_ENDPOINT             = var.rds_endpoint
    }
  }

  vpc_config {
    subnet_ids         = var.subnet_ids
    security_group_ids = [aws_security_group.lambda.id]
  }

  tracing_config { mode = "Active" }

  tags = { Name = "${var.project_name}-rotation-lambda", Environment = var.environment }
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${aws_lambda_function.rotation.function_name}"
  retention_in_days = 30
  tags              = { Name = "${var.project_name}-lambda-logs" }
}

resource "aws_lambda_permission" "secretsmanager" {
  statement_id  = "AllowSecretsManagerInvocation"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.rotation.function_name
  principal     = "secretsmanager.amazonaws.com"
  source_arn    = var.secret_arn
}
