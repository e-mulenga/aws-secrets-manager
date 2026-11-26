output "secret_arn" {
  value = module.secrets_manager.secret_arn
}

output "secret_name" {
  value = module.secrets_manager.secret_name
}

output "rds_endpoint" {
  value = module.rds.endpoint
}

output "rotation_lambda_arn" {
  value = module.lambda.rotation_lambda_arn
}

output "application_role_arn" {
  value = module.iam.application_role_arn
}

output "secretsmanager_endpoint_id" {
  description = "Interface endpoint created by this stack, or null when the Landing Zone provides one."
  value       = one(aws_vpc_endpoint.secretsmanager[*].id)
}

output "alerts_topic_arn" {
  value = one(aws_sns_topic.alerts[*].arn)
}

output "key_strategy" {
  description = "Landing Zone key strategy this stack followed."
  value       = local.key_strategy
}

output "test_secret_command" {
  value = "aws secretsmanager get-secret-value --secret-id ${module.secrets_manager.secret_name} --region ${var.primary_region} --query SecretString --output text"
}

output "test_rotation_command" {
  value = "aws secretsmanager rotate-secret --secret-id ${module.secrets_manager.secret_name} --region ${var.primary_region}"
}

output "deployment_summary" {
  value = {
    environment              = var.environment
    primary_region           = var.primary_region
    replica_region           = var.enable_cross_region_replication ? var.replica_region : "disabled"
    secret_name              = module.secrets_manager.secret_name
    rotation_days            = var.rotation_days
    encryption               = local.secret_kms_key_arn == null ? "AWS-managed key" : "Customer-managed key"
    cross_region_replication = var.enable_cross_region_replication
  }
}
