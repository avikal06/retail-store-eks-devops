variable "environment_name" {
  description = "Deployment environment (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region to deploy backend (e.g., us-west-2)"
  type        = string
  default     = "us-east-1"
}

# CHANGED: fixed bucket name instead of a random suffix, so every other
# Terraform project can reference the bucket before it exists.
variable "tfstate_bucket_name" {
  description = "Globally unique name of the S3 bucket that stores Terraform state"
  type        = string
  default     = "tfstate-retail-dev-us-east-1-avikal06"
}
