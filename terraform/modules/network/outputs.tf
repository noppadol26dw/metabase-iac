output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs (ALB tier)."
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "Private subnet IDs (ECS + RDS tier)."
  value       = module.vpc.private_subnets
}

output "azs" {
  description = "Standard availability zones in use."
  value       = local.azs
}

output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = module.alb_sg.security_group_id
}

output "ecs_security_group_id" {
  description = "ECS task security group ID."
  value       = module.ecs_sg.security_group_id
}

output "rds_security_group_id" {
  description = "RDS security group ID. Ingress is sourced only from the ECS SG."
  value       = module.rds_sg.security_group_id
}
