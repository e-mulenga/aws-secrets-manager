# ============================================================
# AWS Secrets Manager: provider configuration.
# provider.tf holds the terraform{} block and every provider (no versions.tf).
# ============================================================

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  # Partial backend: bucket and region come from environments/<env>/backend.hcl, the key from scripts/tf.sh.
  backend "s3" {}
}

# Cape Town: every service used here (Secrets Manager, Lambda, RDS, EventBridge, SNS, CloudWatch) is offered in af-south-1
# (docs/regional-availability.md), so no Ireland provider alias is needed. The secret replica in eu-west-1 is created by the
# secret's own `replica` block, which takes a Region name.
provider "aws" {
  region = var.primary_region

  default_tags {
    tags = {
      Project     = "AWS-Secrets-Manager"
      Environment = var.environment
      ManagedBy   = "Terraform"
      Owner       = var.owner
      CostCenter  = var.cost_center
      Repository  = "your-repo-name"
    }
  }
}

provider "aws" {
  alias  = "replica"
  region = var.replica_region
  default_tags {
    tags = {
      Project    = "AWS-Secrets-Manager"
      ManagedBy  = "Terraform"
      Owner      = var.owner
      Repository = "your-repo-name"
      CostCenter = var.cost_center
    }
  }
}
