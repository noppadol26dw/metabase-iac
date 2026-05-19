output "alb_dns_name" {
  description = "Public DNS name of the ALB."
  value       = module.alb.dns_name
}

output "alb_arn" {
  description = "ARN of the ALB."
  value       = module.alb.arn
}

output "metabase_url" {
  description = "URL to reach Metabase."
  value       = "http://${module.alb.dns_name}"
}

output "target_group_arn" {
  description = "Target group ARN."
  value       = module.alb.target_groups["metabase"].arn
}

output "ecs_cluster_name" {
  description = "ECS cluster name."
  value       = module.ecs.cluster_name
}

output "ecs_cluster_arn" {
  description = "ECS cluster ARN."
  value       = module.ecs.cluster_arn
}

output "ecs_service_name" {
  description = "ECS service name."
  value       = try(module.ecs.services["metabase"].name, local.service_name)
}

output "log_group_name" {
  description = "CloudWatch log group containing Metabase container logs."
  value       = aws_cloudwatch_log_group.metabase.name
}

output "container_name" {
  description = "Name of the Metabase container."
  value       = local.container_name
}
