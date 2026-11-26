variable "name_prefix" {
  type = string
}

variable "function_name" {
  type = string
}

variable "secret_arn" {
  type = string
}

variable "package_dir" {
  type        = string
  description = "Directory built by scripts/build-lambda.sh (handler plus dependencies)."
}

variable "subnet_ids" {
  type = list(string)
}

variable "vpc_id" {
  description = "VPC ID hosting the rotation Lambda and Secrets Manager interface endpoint"
  type        = string
}

variable "vpc_cidr_block" {
  type = string
}

variable "db_security_group" {
  type = string
}

variable "execution_role" {
  type = string
}

variable "log_retention_days" {
  type = number
}

variable "environment" {
  type = string
}

variable "additional_tags" {
  type    = map(string)
  default = {}
}
