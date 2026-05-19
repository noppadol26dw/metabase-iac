variable "aws_region" {
  description = "AWS region. Must have at least two standard AZs."
  type        = string
  default     = "ap-southeast-1"
}

variable "project" {
  description = "Project name. Used as a name prefix and tag value."
  type        = string
  default     = "metabase"
}

variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the public subnets (one per AZ)."
  type        = list(string)
  default     = ["10.20.0.0/24", "10.20.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for the private subnets (one per AZ)."
  type        = list(string)
  default     = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "db_name" {
  description = "Initial database name."
  type        = string
  default     = "metabase"
}

variable "db_username" {
  description = "RDS master username."
  type        = string
  default     = "metabase_admin"
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "RDS allocated storage (GB)."
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "PostgreSQL engine version."
  type        = string
  default     = "16.14"
}

variable "metabase_image" {
  description = "Metabase image repo."
  type        = string
  default     = "metabase/metabase"
}

variable "metabase_image_tag" {
  description = "Metabase image tag. Pin for reproducible deploys."
  type        = string
  default     = "v0.61.2"
}

variable "metabase_cpu" {
  description = "Fargate CPU units."
  type        = number
  default     = 1024
}

variable "metabase_memory" {
  description = "Fargate memory (MiB)."
  type        = number
  default     = 2048
}

variable "metabase_desired_count" {
  description = "Number of Metabase tasks."
  type        = number
  default     = 1
}

variable "log_retention_days" {
  description = "CloudWatch log retention."
  type        = number
  default     = 1
}
