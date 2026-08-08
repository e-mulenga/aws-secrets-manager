output "secret_arn"           { value = module.secrets_manager.secret_arn }
output "secret_name"          { value = module.secrets_manager.secret_name }
output "kms_key_arn"          { value = var.create_kms_key ? aws_kms_key.secrets[0].arn : "AWS-managed" }
output "rds_endpoint"         { value = module.rds.rds_endpoint }
output "rotation_lambda_arn"  { value = module.lambda.rotation_lambda_arn }
output "application_role_arn" { value = module.iam.application_role_arn }
output "vpc_endpoint_id"      { value = aws_vpc_endpoint.secretsmanager.id }
output "cloudwatch_log_group" { value = aws_cloudwatch_log_group.secrets_audit.name }

output "test_secret_command" {
  value = "aws secretsmanager get-secret-value --secret-id ${module.secrets_manager.secret_name} --region ${var.aws_region} --query SecretString --output text"
}
output "test_rotation_command" {
  value = "aws secretsmanager rotate-secret --secret-id ${module.secrets_manager.secret_name} --region ${var.aws_region}"
}

output "deployment_summary" {
  value = {
    environment              = var.environment
    primary_region           = var.aws_region
    replica_region            = var.enable_cross_region_replication ? var.replica_region : "disabled"
    secret_name               = module.secrets_manager.secret_name
    rotation_days              = var.rotation_days
    kms_encryption              = var.create_kms_key ? "Customer-managed key" : "AWS-managed key"
    cross_region_replication   = var.enable_cross_region_replication
  }
}
