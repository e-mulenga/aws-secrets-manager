variable "secret_name" {
  type = string
}

variable "kms_key_arn" {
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

variable "enable_cross_region_replication" {
  type = bool
}

variable "replica_region" {
  type = string
}

variable "environment" {
  type = string
}

variable "project_name" {
  type = string
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}
