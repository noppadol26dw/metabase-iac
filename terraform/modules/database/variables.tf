variable "name_prefix" {
  description = "Name prefix applied to all database resources."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the RDS subnet group."
  type        = list(string)
}

variable "vpc_security_group_ids" {
  description = "Security group IDs attached to the RDS instance. The RDS SG (from the network module) belongs here."
  type        = list(string)
}

variable "db_name" {
  description = "Initial database name."
  type        = string
  default     = "metabase"
}

variable "username" {
  description = "Master username."
  type        = string
  default     = "metabase_admin"
}

variable "engine_version" {
  description = "PostgreSQL engine version. Must exist in RDS for the chosen region."
  type        = string
  default     = "16.14"
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Allocated storage (GB)."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Storage autoscaling ceiling (GB). 0 disables autoscaling."
  type        = number
  default     = 40
}

variable "backup_retention_period" {
  description = "Days of automated backups to retain."
  type        = number
  default     = 7
}

variable "multi_az" {
  description = "Whether to deploy Multi-AZ. Off for demo, on for prod."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Whether to enable deletion protection. Off for demo so reviewer can destroy."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy. True for demo."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
