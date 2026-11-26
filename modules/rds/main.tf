# PostgreSQL instance in the Landing Zone database subnet group. The subnet group is read from the Landing Zone.

resource "aws_security_group" "rds" {
  name        = "${var.name_prefix}-rds"
  description = "PostgreSQL from the rotation Lambda and listed application security groups only"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name_prefix}-rds" }
}

resource "aws_vpc_security_group_ingress_rule" "from_clients" {
  count                        = length(var.allowed_security_group_ids)
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "PostgreSQL from an allowed client"
}

resource "aws_db_instance" "main" {
  identifier        = "${var.name_prefix}-postgres"
  engine            = "postgres"
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  password          = var.db_password

  # Restoring from a snapshot (migration) keeps the snapshot's database and user; the master password is reset to db_password.
  snapshot_identifier = var.snapshot_identifier
  db_name             = var.snapshot_identifier == null ? var.db_name : null
  username            = var.snapshot_identifier == null ? var.db_username : null

  db_subnet_group_name   = var.db_subnet_group_name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  # Null kms_key_id uses the AWS-managed aws/rds key (Landing Zone key_strategy aws-managed).
  storage_encrypted = true
  kms_key_id        = var.kms_key_arn

  multi_az                = var.environment == "prod"
  backup_retention_period = 7
  copy_tags_to_snapshot   = true

  # Prod keeps a final snapshot and cannot be deleted by accident.
  skip_final_snapshot       = var.environment != "prod"
  final_snapshot_identifier = var.environment == "prod" ? "${var.name_prefix}-postgres-final" : null
  deletion_protection       = var.environment == "prod"

  monitoring_interval             = var.environment == "prod" ? 60 : 0
  monitoring_role_arn             = var.environment == "prod" ? var.monitoring_role_arn : null
  performance_insights_enabled    = true
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  auto_minor_version_upgrade      = true

  tags = merge({ Name = "${var.name_prefix}-postgres", Environment = var.environment }, var.additional_tags)

  lifecycle {
    # The password is rotated by Secrets Manager after the first apply; Terraform must not reset it.
    ignore_changes = [password]
  }
}
