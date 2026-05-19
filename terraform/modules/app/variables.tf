variable "name_prefix" {
  description = "Name prefix applied to all app-tier resources."
  type        = string
}

variable "aws_region" {
  description = "AWS region (needed for CloudWatch log driver configuration)."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs (for the ALB)."
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs (for the ECS tasks)."
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group ID to attach to the ALB."
  type        = string
}

variable "ecs_security_group_id" {
  description = "Security group ID to attach to the ECS tasks."
  type        = string
}

variable "db_endpoint" {
  description = "RDS endpoint hostname."
  type        = string
}

variable "db_port" {
  description = "RDS port."
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Application database name."
  type        = string
}

variable "db_username" {
  description = "Master DB username (matches what RDS stores in the managed secret)."
  type        = string
}

variable "db_password_secret_arn" {
  description = "ARN of the RDS-managed Secrets Manager secret holding the master credentials JSON."
  type        = string
}

variable "metabase_image" {
  description = "Metabase image repo (without tag)."
  type        = string
  default     = "metabase/metabase"
}

variable "metabase_image_tag" {
  description = "Metabase image tag. Pin to a specific version for reproducibility."
  type        = string
  default     = "v0.55.6"
}

variable "cpu" {
  description = "Fargate task CPU units (1024 = 1 vCPU)."
  type        = number
  default     = 1024
}

variable "memory" {
  description = "Fargate task memory (MiB)."
  type        = number
  default     = 2048
}

variable "desired_count" {
  description = "Number of Metabase tasks."
  type        = number
  default     = 1
}

variable "log_retention_days" {
  description = "CloudWatch log retention."
  type        = number
  default     = 14
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
