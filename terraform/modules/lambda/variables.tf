variable "secret_arn" {
  type = string
}

variable "kms_key_arn" {
  type    = string
  default = null
}

variable "rds_endpoint" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "vpc_id" {
  type = string
}

variable "execution_role" {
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
