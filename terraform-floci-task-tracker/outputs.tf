output "s3_bucket_name" {
  description = "Name of the attachments bucket"
  value       = aws_s3_bucket.attachments.bucket
}

output "dynamodb_table_name" {
  description = "Name of the task table"
  value       = aws_dynamodb_table.tasks.name
}

output "sqs_queue_url" {
  description = "URL of the task-processing queue"
  value       = aws_sqs_queue.task_processing.url
}

output "sns_topic_arn" {
  description = "ARN of the task notifications topic"
  value       = aws_sns_topic.task_notifications.arn
}

output "ssm_parameter_name" {
  description = "Name of the environment parameter"
  value       = aws_ssm_parameter.environment.name
}
