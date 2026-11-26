# ============================================================
# Landing Zone consumption (source of truth).
# This stack never creates VPCs, subnets, route tables, internet gateways, NAT, KMS keys, the platform SNS topic, logging
# buckets, GuardDuty, Security Hub, ECR repositories, state buckets or the GitHub OIDC provider. Everything below is READ
# from the Landing Zone's remote state.
# ============================================================

variable "landing_zone_state_bucket" {
  description = "S3 bucket holding the Landing Zone Terraform state (Landing Zone output: terraform_state.bucket)."
  type        = string
}

variable "landing_zone_state_key" {
  description = "S3 key of the Landing Zone Terraform state (Landing Zone output: terraform_state.key)."
  type        = string
}

variable "landing_zone_state_region" {
  description = "Region of the Landing Zone state bucket (Landing Zone output: terraform_state.region)."
  type        = string
}

variable "expected_landing_zone_contract_version" {
  description = "Landing Zone contract_schema_version this stack was written against."
  type        = string
  default     = "2"
}

data "terraform_remote_state" "landing_zone" {
  backend = "s3"

  config = {
    bucket  = var.landing_zone_state_bucket
    key     = var.landing_zone_state_key
    region  = var.landing_zone_state_region
    encrypt = true
  }
}

data "aws_caller_identity" "current" {}

locals {
  lz = data.terraform_remote_state.landing_zone.outputs

  account_id  = data.aws_caller_identity.current.account_id
  name_prefix = "${var.project_name}-${var.environment}"

  # ---- Network (af-south-1 block of the Landing Zone) ----
  lz_primary           = try(local.lz.af_south_1, {})
  vpc_id               = try(local.lz_primary.vpc_id, local.lz.vpc_id)
  vpc_cidr_block       = try(local.lz_primary.vpc_cidr_block, local.lz.vpc_cidr_block)
  private_subnet_ids   = try(local.lz_primary.private_subnet_ids, local.lz.private_subnet_ids)
  db_subnet_group_name = try(local.lz_primary.db_subnet_group, local.lz.database_subnet_group_name)

  # ---- Keys: the Landing Zone exports an rds key slot and no secrets slot. A null ARN means the AWS-managed key is used. ----
  key_strategy       = try(local.lz.key_strategy, "aws-managed")
  rds_kms_key_arn    = try(local.lz.shared_kms_keys.rds.arn, null)
  secret_kms_key_arn = var.secret_kms_key_arn != null ? var.secret_kms_key_arn : try(local.lz.shared_kms_keys.secrets.arn, null)

  # ---- Alerting: the platform topic lives in af-south-1, the same Region as the alarms here ----
  monitoring_topic_arn = try(local.lz.monitoring_topic_arn, null)

  # ---- Private access to Secrets Manager: create an endpoint only if the Landing Zone does not provide one ----
  lz_has_secretsmanager_endpoint = contains(try(local.lz.vpc_interface_endpoints.af_south_1.service_names, []), "secretsmanager")
  create_secretsmanager_endpoint = var.create_secretsmanager_endpoint && !local.lz_has_secretsmanager_endpoint
}

resource "terraform_data" "landing_zone_contract" {
  lifecycle {
    precondition {
      condition     = try(local.lz.contract_schema_version, "") == var.expected_landing_zone_contract_version
      error_message = "The Landing Zone contract_schema_version does not match expected_landing_zone_contract_version. Review the Landing Zone changelog before applying."
    }

    precondition {
      condition     = var.primary_region == try(local.lz_primary.region, var.primary_region)
      error_message = "primary_region must equal the Landing Zone af_south_1 region."
    }

    precondition {
      condition     = length(local.private_subnet_ids) >= 2
      error_message = "The Landing Zone must export at least two private subnets for the rotation Lambda."
    }
  }
}
