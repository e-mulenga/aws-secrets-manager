variable "aws_region" {
  type    = string
  default = "us-east-1"
}
variable "replica_region" {
  type    = string
  default = "eu-west-1"
}
variable "environment" {
  type    = string
  default = "dev"
}
variable "project_name" {
  type    = string
  default = "secrets-mgr"
}

variable "secret_name" {
  type    = string
  default = "rds/prod/db-credentials"
}
variable "rotation_days" {
  type    = number
  default = 30
  validation {
    condition     = var.rotation_days >= 1 && var.rotation_days <= 365
    error_message = "Rotation days must be between 1 and 365."
  }
}
variable "enable_cross_region_replication" {
  type    = bool
  default = true
}
variable "recovery_window_days" {
  type    = number
  default = 7
  validation {
    condition     = var.recovery_window_days == 0 || (var.recovery_window_days >= 7 && var.recovery_window_days <= 30)
    error_message = "Recovery window must be 0 or between 7 and 30 days."
  }
}

variable "create_kms_key" {
  type    = bool
  default = true
}
variable "kms_key_deletion_days" {
  type    = number
  default = 30
}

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

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}
variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}
variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.10.0/24", "10.0.11.0/24"]
}
variable "availability_zones" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b"]
}

variable "cloudwatch_retention_days" {
  type    = number
  default = 90
}
variable "alarm_email" {
  type    = string
  default = "emmanuelmulenga1207@yahoo.com"
}
variable "enable_rotation_alarms" {
  type    = bool
  default = true
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}

variable "monitoring_role_arn" {
  type    = string
  default = null
}