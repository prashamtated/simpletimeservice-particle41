output "alb_dns_name" {
  value       = aws_lb.this.dns_name
  description = "Public DNS name of the ALB."
}

output "alb_zone_id" {
  value       = aws_lb.this.zone_id
  description = "ALB canonical hosted zone ID (useful for Route53 alias records)."
}

output "service_name" {
  value       = aws_ecs_service.this.name
  description = "ECS service name."
}

output "cluster_name" {
  value       = aws_ecs_cluster.this.name
  description = "ECS cluster name."
}

output "log_group_name" {
  value       = aws_cloudwatch_log_group.this.name
  description = "CloudWatch log group for container logs."
}
