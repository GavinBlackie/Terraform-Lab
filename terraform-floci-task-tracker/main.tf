resource "aws_s3_bucket" "attachments" {
  bucket = var.bucket_name

  tags = {
    Project     = var.project_name
    Environment = "development"
    ManagedBy   = "Terraform"
  }
}

# DynamoDB NoSQL database with key named task_id
resource "aws_dynamodb_table" "tasks" {
    name            = "${var.project_name}-tasks"
    billing_mode    = "PAY_PER_REQUEST"
    hash_key        = "task_id"

    attribute {
      name = "task_id"
      type = "S"
    }

    tags = {
        Project     = var.project_name
        ManagedBy   = "Terraform"
    }
}

# SQS resource - Simple Query Service that holds messages until they are processed
resource "aws_sqs_queue" "task_processing" {
  name                       = "${var.project_name}-processing-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 86400

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

# The SNS topic - the public-subscribe notification channel
resource "aws_sns_topic" "task_notifications" {
  name = "${var.project_name}-notifications"

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

# Stores a non secret config value of "development"
resource "aws_ssm_parameter" "environment" {
  name  = "/${var.project_name}/environment"
  type  = "String"
  value = "development"

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}