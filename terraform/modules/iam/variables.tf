variable "secret_arn"      { type = string }
variable "kms_key_arn"     { 
  type = string
  default = null 
}
variable "account_id"      { type = string }
variable "environment"     { type = string }
variable "project_name"    { type = string }
variable "additional_tags" { 
  type = map(string)
  default = {} 
}
