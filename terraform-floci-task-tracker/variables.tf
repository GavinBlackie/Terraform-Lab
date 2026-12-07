variable "aws_region" {
  description = "AWS region used by the Terraform provider"
  type        = string
  default     = "us-east-1"
}

variable "floci_endpoint" {
  description = "Local Floci AWS API endpoint"
  type        = string
  default     = "http://localhost:4566"
}

variable "project_name" {
  description = "Short project name used in resource names"
  type        = string
  default     = "task-tracker"
}

variable "bucket_name" {
  description = "Globally unique-style name for the local S3 bucket"
  type        = string
  default     = "floci-task-tracker-attachments"
}