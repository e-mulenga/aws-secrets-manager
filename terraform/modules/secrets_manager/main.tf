resource "random_password" "initial" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
  min_upper    = 2
  min_lower    = 2
  min_numeric  = 2
  min_special  = 2
}

resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = var.secret_name
  description             = "RDS credentials — automated rotation enabled"
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.recovery_window_days

  dynamic "replica" {
    for_each = var.enable_cross_region_replication ? [1] : []
    content {
      region     = var.replica_region
      kms_key_id = var.kms_key_arn
    }
  }

  tags = merge({ Name = var.secret_name, Environment = var.environment, Rotation = "Enabled" }, var.additional_tags)
}

resource "aws_secretsmanager_secret_version" "initial" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = "dbadmin"
    password = random_password.initial.result
    host     = "placeholder-update-after-rds-deploy"
    port     = 5432
    dbname   = "appdb"
    engine   = "postgres"
  })
  lifecycle { ignore_changes = [secret_string] }
}

resource "aws_secretsmanager_secret_rotation" "db_credentials" {
  secret_id           = aws_secretsmanager_secret.db_credentials.id
  rotation_lambda_arn = var.rotation_lambda_arn
  rotation_rules      { automatically_after_days = var.rotation_days }
  depends_on = [aws_secretsmanager_secret_version.initial]
}
