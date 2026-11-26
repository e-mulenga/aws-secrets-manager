# ---- Identity -----------------------------------------------
variable "organization_name" {
  description = "Organization name used for governance and naming"
  type        = string
  default     = ""
}

variable "environment" {
  type        = string
  description = "Deployment tier: dev | test | prod."
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

variable "project_name" {
  type        = string
  description = "Short name used in resource names."
  default     = "secrets-mgr"
}

variable "owner" {
  type        = string
  description = "Team or person responsible for this stack (tag)."
}

variable "cost_center" {
  type        = string
  description = "Cost center code for billing allocation (tag)."
}

# ---- Regions ------------------------------------------------
variable "primary_region" {
  type        = string
  description = "Cape Town. Secrets Manager, Lambda, RDS, EventBridge, SNS and CloudWatch all run here."
  default     = "af-south-1"
}

variable "replica_region" {
  type        = string
  description = "Region of the secret replica (disaster recovery)."
  default     = "eu-west-1"
}

# ---- Secret and rotation ------------------------------------
variable "secret_name" {
  type        = string
  description = "Name of the database credentials secret."
  default     = "rds/dev/db-credentials"
}

variable "rotation_days" {
  type        = number
  description = "Days between automatic rotations."
  default     = 30
  validation {
    condition     = var.rotation_days >= 1 && var.rotation_days <= 365
    error_message = "Rotation days must be between 1 and 365."
  }
}

variable "recovery_window_days" {
  type        = number
  description = "Recovery window when the secret is deleted (0 deletes immediately)."
  default     = 7
  validation {
    condition     = var.recovery_window_days == 0 || (var.recovery_window_days >= 7 && var.recovery_window_days <= 30)
    error_message = "Recovery window must be 0 or between 7 and 30 days."
  }
}

variable "enable_cross_region_replication" {
  type        = bool
  description = "Replicate the secret to replica_region."
  default     = true
}

variable "secret_kms_key_arn" {
  type        = string
  description = "Optional customer-managed key for the secret (af-south-1). Null uses the AWS-managed aws/secretsmanager key unless the Landing Zone exports shared_kms_keys.secrets."
  default     = null
}

variable "replica_kms_key_arn" {
  type        = string
  description = "Optional customer-managed key in replica_region for the replica. Null uses the AWS-managed key."
  default     = null
}

# ---- Database -----------------------------------------------
variable "db_name" {
  type    = string
  default = "appdb"
}

variable "db_username" {
  type      = string
  default   = "dbadmin"
  sensitive = true
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_engine_version" {
  type    = string
  default = "15"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_snapshot_identifier" {
  type        = string
  description = "Snapshot (in the primary Region) to restore the database from when migrating an existing database. Null creates an empty database."
  default     = null
}

variable "db_client_security_group_ids" {
  type        = list(string)
  description = "Security groups of the applications that connect to the database (the rotation Lambda is added automatically)."
  default     = []
}

# ---- Network ------------------------------------------------
variable "create_secretsmanager_endpoint" {
  type        = bool
  description = "Create a Secrets Manager interface endpoint in the Landing Zone VPC. The Landing Zone has no NAT and no endpoints, so the rotation Lambda needs it. Ignored when the Landing Zone already provides one."
  default     = true
}

# ---- Operations ---------------------------------------------
variable "cloudwatch_retention_days" {
  type    = number
  default = 365
}

variable "enable_rotation_alarms" {
  type    = bool
  default = true
}

variable "alarm_email" {
  type        = string
  description = "Optional email subscribed to the rotation alerts topic. Empty means no subscription."
  default     = ""
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}
