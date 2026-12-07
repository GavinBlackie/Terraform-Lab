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