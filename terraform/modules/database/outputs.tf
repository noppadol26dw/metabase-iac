output "endpoint" {
  description = "RDS endpoint hostname (without port). Reachable only from inside the VPC."
  value       = module.rds.db_instance_address
}

output "port" {
  description = "RDS port."
  value       = module.rds.db_instance_port
}

output "db_name" {
  description = "Initial database name."
  value       = module.rds.db_instance_name
}

output "username" {
  description = "Master username."
  value       = module.rds.db_instance_username
  sensitive   = true
}

output "instance_id" {
  description = "RDS instance identifier."
  value       = module.rds.db_instance_identifier
}

output "master_user_secret_arn" {
  description = "ARN of the RDS-managed master user secret (Secrets Manager). Format is {\"username\":\"...\",\"password\":\"...\"}."
  value       = module.rds.db_instance_master_user_secret_arn
}
