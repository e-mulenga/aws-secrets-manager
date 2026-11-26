variable "secret_name" {
  type = string
}

variable "kms_key_arn" {
  type    = string
  default = null
}

variable "replica_kms_key_arn" {
  type    = string
  default = null
}

variable "recovery_window_days" {
  type = number
}

variable "rotation_days" {
  type = number
}

variable "rotation_lambda_arn" {
  type = string
}

variable "enable_replication" {
  type = bool
}

variable "replica_region" {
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

variable "db_host" {
  type = string
}

variable "db_port" {
  type = number
}

variable "db_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}
