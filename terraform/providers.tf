terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws     = { source = "hashicorp/aws", version = "~> 5.0" }
    random  = { source = "hashicorp/random", version = "~> 3.5" }
    archive = { source = "hashicorp/archive", version = "~> 2.4" }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project    = "AWS-Secrets-Manager"
      ManagedBy  = "Terraform"
      Owner      = "Emmanuel Mulenga"
      Repository = "github.com/e-mulenga/aws-secrets-manager"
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
      Owner      = "Emmanuel Mulenga"
      Repository = "github.com/e-mulenga/aws-secrets-manager"
    }
  }
}
