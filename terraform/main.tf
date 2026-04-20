###############################################################################
# SimpleTimeService — root module
#
# Architecture: ECS Fargate behind an internet-facing Application Load Balancer.
#
#   Internet ──> ALB (public subnets) ──> Fargate tasks (private subnets)
#                                          │
#                                          └── NAT Gateway ──> Internet (egress only)
#
# Rationale (see README for the long version):
#   * Fargate = no servers/patches to manage, cheapest "always-on" container
#     option on AWS, supports awsvpc networking so tasks land in private subnets.
#   * ALB gives us a stable DNS name, health checks, HTTP(S) termination, and
#     is the only resource exposed to the internet.
###############################################################################

module "vpc" {
  source = "./modules/vpc"

  project        = var.project
  cidr_block     = var.vpc_cidr
  azs            = var.azs
  one_nat_per_az = var.one_nat_per_az
}

module "service" {
  source = "./modules/ecs-service"

  name               = var.project
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  container_image    = var.container_image
  container_port     = var.container_port
  listener_port      = var.listener_port
  desired_count      = var.desired_count
  task_cpu           = var.task_cpu
  task_memory        = var.task_memory
  enable_autoscaling = var.enable_autoscaling
}
