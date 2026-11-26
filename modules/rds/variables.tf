variable "name_prefix" {
  type = string
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_instance_class" {
  type = string
}

variable "db_engine_version" {
  type = string
}

variable "db_allocated_storage" {
  type = number
}

variable "db_subnet_group_name" {
  type        = string
  description = "Database subnet group exported by the Landing Zone."
}

variable "vpc_id" {
  type = string
}

variable "kms_key_arn" {
  type    = string
  default = null
}

variable "allowed_security_group_ids" {
  type = list(string)
}

variable "monitoring_role_arn" {
  type    = string
  default = null
}

variable "environment" {
  type = string
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}

variable "snapshot_identifier" {
  type    = string
  default = null
}
