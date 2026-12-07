# Infrastructure as Code with Terraform and Floci
## Project: Task Tracker Cloud Infrastructure

This hands-on guide introduces Infrastructure as Code (IaC) with **Terraform** and provisions a small AWS-style backend on **Floci**. You will create:

- **Amazon S3** — store application attachments or static files.
- **Amazon DynamoDB** — store task records.
- **Amazon SQS** — queue background task-processing messages.
- **Amazon SNS** — publish task-status notifications.
- **AWS Systems Manager Parameter Store (SSM)** — store a non-sensitive application setting.

All resources are created locally through Floci at `http://localhost:4566`. This project does not create resources in your real AWS account and does not require AWS credentials.

---

# 1. Learning objectives

By completing this project, students will be able to:

1. Explain Infrastructure as Code and its benefits.
2. Explain Terraform configuration, providers, resources, variables, outputs, and state.
3. Configure the Terraform AWS provider to use a local AWS-compatible endpoint.
4. Provision S3, DynamoDB, SQS, SNS, and SSM resources.
5. Preview changes with `terraform plan`.
6. Deploy infrastructure with `terraform apply`.
7. inspect deployed resources with the AWS CLI.
8. Modify infrastructure and remove it with `terraform destroy`.

# 2. What is Infrastructure as Code?

Infrastructure as Code means defining infrastructure in machine-readable configuration files instead of creating every resource manually in a web console.

For example, instead of manually creating an S3 bucket, you declare it in Terraform:

```hcl
resource "aws_s3_bucket" "attachments" {
  bucket = var.bucket_name
}
```

Terraform compares the desired configuration with its state and the provider's view of the infrastructure. It then proposes and performs the changes required to reach the declared configuration.

## Key Terraform concepts

| Concept | Meaning |
|---|---|
| Provider | Plugin that allows Terraform to manage a platform, such as AWS. |
| Resource | An infrastructure object to create, update, or delete. |
| Variable | An input value that makes configuration reusable. |
| Output | A value displayed after Terraform applies a configuration. |
| State | Terraform's record of resources it manages. |
| Plan | Preview of the changes Terraform intends to make. |
| Apply | Executes the planned changes. |
| Destroy | Deletes resources managed by the configuration. |

# 3. Project scenario

A small organization is developing a **Task Tracker** application. Users create tasks, the application stores task information, and background workers process task events. The infrastructure will be:

- An S3 bucket for task attachments.
- A DynamoDB table for task records.
- An SQS queue for asynchronous task-processing messages.
- An SNS topic for task-status notifications.
- An SSM parameter containing the application environment name.

## Architecture

```mermaid
flowchart TD
    U[Task Tracker Application]
    U -->|Upload attachments| S3[Amazon S3 Bucket]
    U -->|Create or read tasks| DDB[(DynamoDB Tasks Table)]
    U -->|Submit background work| SQS[Amazon SQS Queue]
    U -->|Publish status event| SNS[Amazon SNS Topic]
    U -->|Read environment setting| SSM[SSM Parameter Store]
    TF[Terraform Configuration] -->|AWS Provider API calls| F[Floci Endpoint :4566]
    F --> S3
    F --> DDB
    F --> SQS
    F --> SNS
    F --> SSM
```

Terraform is the provisioning tool. Floci receives the AWS API requests and emulates the services locally.

# 4. Prerequisites

Install the following on your Windows computer:

1. **Docker Desktop** — to run Floci.
2. **Terraform CLI** — to run Terraform commands.
3. **AWS CLI v2** — to inspect the resources created in Floci.
4. **Visual Studio Code** (recommended) — to edit `.tf` files.


# 6. Create the Terraform project

Create a separate project folder:

```powershell
mkdir C:\terraform-floci-task-tracker
cd C:\terraform-floci-task-tracker
```

Create the following files:

```text
terraform-floci-task-tracker/
│
├── versions.tf
├── provider.tf
├── variables.tf
├── main.tf
├── outputs.tf
├── terraform.tfvars
└── .gitignore
```

Terraform automatically loads files ending in `.tf` from the same directory. Splitting the configuration into files is for organization; Terraform treats them as one module.

# 7. Configure Terraform and the AWS provider

Create **versions.tf**:

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
```

This declares the Terraform version requirement and the HashiCorp AWS provider dependency. The `~> 6.0` constraint allows compatible 6.x releases. Terraform will record the selected provider version in `.terraform.lock.hcl` after initialization.

Create **provider.tf**:

```hcl
provider "aws" {
  region     = var.aws_region
  access_key = "test"
  secret_key = "test"

  # These settings are for local emulator use.
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    s3       = var.floci_endpoint
    dynamodb = var.floci_endpoint
    sqs      = var.floci_endpoint
    sns      = var.floci_endpoint
    ssm      = var.floci_endpoint
  }
}
```

**Important:** Every AWS service used by this project has an endpoint configured. If you add another AWS service later, configure its endpoint too. The dummy credentials are for the local emulator only; do not use this provider configuration as-is for production AWS.

# 8. Define input variables

Create **variables.tf**:

```hcl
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
```

Variables make the configuration easier to reuse. For example, you can change the project name without editing every resource block.

# 9. Define the infrastructure resources

Create **main.tf**. This file defines the five resources.

## 9.1 S3 bucket

```hcl
resource "aws_s3_bucket" "attachments" {
  bucket = var.bucket_name

  tags = {
    Project     = var.project_name
    Environment = "development"
    ManagedBy   = "Terraform"
  }
}
```

The resource has two identifiers:

- `aws_s3_bucket` is the Terraform resource type.
- `attachments` is the local Terraform name used to refer to this resource elsewhere.

The `bucket` argument sets the bucket name. Tags help identify ownership and purpose.

## 9.2 DynamoDB table

Add this to **main.tf**:

```hcl
resource "aws_dynamodb_table" "tasks" {
  name         = "${var.project_name}-tasks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "task_id"

  attribute {
    name = "task_id"
    type = "S"
  }

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}
```

This creates a table with a string partition key named `task_id`.

Example task item:

```json
{
  "task_id": "TASK-1001",
  "title": "Prepare project report",
  "status": "IN_PROGRESS",
  "priority": "HIGH"
}
```

`PAY_PER_REQUEST` is the DynamoDB on-demand billing mode setting. Floci emulates the API; this local exercise does not incur DynamoDB charges.

## 9.3 SQS queue

Add:

```hcl
resource "aws_sqs_queue" "task_processing" {
  name                       = "${var.project_name}-processing-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 86400

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}
```

The queue holds messages until a worker processes them. The visibility timeout temporarily hides a received message from other consumers while it is being processed.

## 9.4 SNS topic

Add:

```hcl
resource "aws_sns_topic" "task_notifications" {
  name = "${var.project_name}-notifications"

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}
```

An SNS topic is a publish/subscribe notification channel. Applications publish messages to the topic and subscribers receive them. This starter project creates the topic but does not add an email subscription, so no email confirmation is required.

## 9.5 SSM parameter

Add:

```hcl
resource "aws_ssm_parameter" "environment" {
  name  = "/${var.project_name}/environment"
  type  = "String"
  value = "development"

  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}
```

This stores a simple, non-secret configuration value. Do not put passwords, API keys, or other secrets in a plain `String` parameter.

# 10. Create Terraform outputs

Create **outputs.tf**:

```hcl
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
```

Outputs display useful values after deployment. Other Terraform modules can also consume outputs when modules are connected.

# 11. Set project values

Create **terraform.tfvars**:

```hcl
aws_region     = "us-east-1"
floci_endpoint = "http://localhost:4566"
project_name   = "task-tracker"
bucket_name    = "floci-task-tracker-attachments"
```

These are example values. S3 bucket names must be unique within the relevant AWS namespace in real AWS. In Floci, use a distinct name if you already created a bucket with this name.

Create **.gitignore**:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
crash.log
crash.*.log
*.tfvars
```

For a classroom project, keep your `terraform.tfvars` locally. Do not commit state files or credentials to source control. The `.terraform.lock.hcl` file should normally be committed so the selected provider version is reproducible.

# 12. Initialize Terraform

Run this command from the project directory:

```powershell
terraform init
```

Terraform downloads the AWS provider and initializes the working directory.

You should see a successful initialization message. It will also create:

- `.terraform/` — provider and module working files.
- `.terraform.lock.hcl` — selected provider version lock file.

If initialization fails, check internet access, Terraform installation, and the provider version constraint.

# 13. Format and validate the configuration

Format the files:

```powershell
terraform fmt
```

Validate the configuration:

```powershell
terraform validate
```

Expected result:

```text
Success! The configuration is valid.
```

Validation checks Terraform configuration structure and arguments. It does not prove that every API operation is supported by the running emulator.

# 14. Preview the infrastructure

Run:

```powershell
terraform plan
```

Terraform displays the resources it intends to create. Look for a summary similar to:

```text
Plan: 5 to add, 0 to change, 0 to destroy.
```

The exact output can vary by provider version. Review the plan before applying it.

# 15. Deploy the infrastructure

Run:

```powershell
terraform apply
```

Terraform displays the proposed changes and asks for confirmation. Type:

```text
yes
```

Terraform sends API requests to Floci and creates the resources.

At the end, Terraform prints the configured outputs, including the S3 bucket name, DynamoDB table name, SQS queue URL, SNS topic ARN, and SSM parameter name.

# 16. Verify the resources using AWS CLI

The AWS CLI must also point to Floci. In PowerShell, set local test credentials:

```powershell
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
$env:AWS_DEFAULT_REGION = "us-east-1"
```

## 16.1 Verify S3

```powershell
aws --endpoint-url http://localhost:4566 s3api list-buckets
```

You should find `floci-task-tracker-attachments` in the output.

## 16.2 Verify DynamoDB

```powershell
aws --endpoint-url http://localhost:4566 dynamodb list-tables
```

Describe the table:

```powershell
aws --endpoint-url http://localhost:4566 dynamodb describe-table --table-name task-tracker-tasks
```

## 16.3 Verify SQS

```powershell
aws --endpoint-url http://localhost:4566 sqs list-queues
```

## 16.4 Verify SNS

```powershell
aws --endpoint-url http://localhost:4566 sns list-topics
```

## 16.5 Verify SSM

```powershell
aws --endpoint-url http://localhost:4566 ssm get-parameter --name /task-tracker/environment
```

The commands above use PowerShell syntax and a single local endpoint. If a command fails, first confirm Floci is running and then check that the service is supported by your installed Floci version.

# 17. Experiment: modify the infrastructure

A key benefit of IaC is that you can change the desired infrastructure in code and let Terraform calculate the difference.

For example, change the SQS visibility timeout in `main.tf`:

```hcl
visibility_timeout_seconds = 60
```

Then run:

```powershell
terraform plan
terraform apply
```

Observe that Terraform proposes an update rather than asking you to recreate the entire project.

You can also change the SSM value from `development` to `testing` and apply again.

# 18. Understand Terraform state

Terraform stores resource information in a local file named:

```text
terraform.tfstate
```

This file maps Terraform resource addresses, such as:

```text
aws_s3_bucket.attachments
```

to the infrastructure objects managed by Terraform.

