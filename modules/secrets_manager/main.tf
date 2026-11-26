resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = var.secret_name
  description             = "RDS credentials with automatic rotation"
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.recovery_window_days

  dynamic "replica" {
    for_each = var.enable_replication ? [1] : []
    content {
      region     = var.replica_region
      kms_key_id = var.replica_kms_key_arn
    }
  }

  tags = merge({ Name = var.secret_name, Environment = var.environment, Rotation = "Enabled" }, var.additional_tags)
}

# The first version holds the real database address and the same password the database was created with, so the first
# rotation can authenticate. Rotation replaces the value afterwards, so changes to it are ignored.
resource "aws_secretsmanager_secret_version" "initial" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_username
    password = var.db_password
    host     = var.db_host
    port     = var.db_port
    dbname   = var.db_name
    engine   = "postgres"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret_rotation" "db_credentials" {
  secret_id           = aws_secretsmanager_secret.db_credentials.id
  rotation_lambda_arn = var.rotation_lambda_arn
  rotate_immediately  = false # first rotation runs on schedule or from scripts/test_rotation.sh

  rotation_rules {
    automatically_after_days = var.rotation_days
  }

  depends_on = [aws_secretsmanager_secret_version.initial]
}
