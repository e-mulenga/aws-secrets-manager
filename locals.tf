locals {
  # Extract "<env>" from a state key like "landing-zone/dev/terraform.tfstate"
  lz_key_parts = split("/", try(data.terraform_remote_state.landing_zone.config.key, ""))
  detected_env = coalesce(
    length(local.lz_key_parts) >= 2 ? local.lz_key_parts[1] : null,
    var.environment,
    terraform.workspace
  )

  secret_name = "rds/${local.detected_env}/db-credentials"
}
