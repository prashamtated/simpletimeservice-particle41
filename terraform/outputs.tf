output "app_url" {
  description = "Public URL for the SimpleTimeService. Open this in a browser after apply."
  value       = "http://${module.service.alb_dns_name}"
}

output "alb_dns_name" {
  value       = module.service.alb_dns_name
  description = "ALB DNS name."
}

output "ecs_cluster" {
  value       = module.service.cluster_name
  description = "ECS cluster name (useful for debugging with awscli/ecs exec)."
}

output "ecs_service" {
  value       = module.service.service_name
  description = "ECS service name."
}

output "log_group" {
  value       = module.service.log_group_name
  description = "CloudWatch log group containing container logs."
}

output "vpc_id" {
  value = module.vpc.vpc_id
}
