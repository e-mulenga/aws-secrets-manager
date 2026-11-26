output "lambda_execution_role_arn" {
  value = aws_iam_role.lambda_execution.arn
}

output "application_role_arn" {
  value = aws_iam_role.application.arn
}

output "instance_profile_name" {
  value = aws_iam_instance_profile.application.name
}

output "rds_monitoring_role_arn" {
  value = aws_iam_role.rds_enhanced_monitoring.arn
}
