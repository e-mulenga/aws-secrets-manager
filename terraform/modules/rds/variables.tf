variable "db_name" {
  type = string
}

variable "db_username" {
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

variable "subnet_ids" {
  type = list(string)
}

variable "vpc_id" {
  type = string
}

variable "kms_key_arn" {
  type    = string
  default = null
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

variable "monitoring_role_arn" {
  type = string
}