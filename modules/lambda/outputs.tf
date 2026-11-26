output "rotation_lambda_arn" {
  description = "Waits for the invoke permission so the rotation can be configured."
  value       = aws_lambda_function.rotation.arn

  depends_on = [aws_lambda_permission.secretsmanager]
}

output "rotation_lambda_name" {
  value = aws_lambda_function.rotation.function_name
}

output "security_group_id" {
  value = aws_security_group.lambda.id
}
