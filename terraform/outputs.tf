output "aws_region" {
  description = "Region the stack lives in. Pass this to `--region` on aws CLI calls."
  value       = var.aws_region
}

output "metabase_url" {
  description = "URL to reach Metabase. Allow ~3-5 minutes after apply for first boot."
  value       = module.app.metabase_url
}

output "alb_dns_name" {
  description = "Public DNS name of the ALB."
  value       = module.app.alb_dns_name
}

output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "rds_endpoint" {
  description = "RDS endpoint hostname. Reachable only from inside the VPC."
  value       = module.database.endpoint
}

output "rds_port" {
  description = "RDS port."
  value       = module.database.port
}

output "rds_instance_id" {
  description = "RDS instance identifier."
  value       = module.database.instance_id
}

output "db_password_secret_arn" {
  description = "Secrets Manager secret holding the RDS master user JSON. ECS reads only the `password` field."
  value       = module.database.master_user_secret_arn
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.app.ecs_cluster_name
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = module.app.ecs_service_name
}

output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = module.network.alb_security_group_id
}

output "ecs_security_group_id" {
  description = "ECS task security group ID."
  value       = module.network.ecs_security_group_id
}

output "rds_security_group_id" {
  description = "RDS security group ID."
  value       = module.network.rds_security_group_id
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group with Metabase container logs."
  value       = module.app.log_group_name
}
