variable "project" {
  description = "Short project name used as a prefix for resource names/tags."
  type        = string
  default     = "simpletimeservice"
}

variable "owner" {
  description = "Owner tag applied to every resource."
  type        = string
  default     = "devops-challenge"
}

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.42.0.0/16"
}

variable "azs" {
  description = "Availability Zones. Keep the list length == 2 for cheapest HA."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "one_nat_per_az" {
  description = "Whether to deploy one NAT Gateway per AZ (HA) or a single shared one."
  type        = bool
  default     = false
}

variable "container_image" {
  description = "Container image (full reference, e.g. ghcr.io/user/repo:tag) that ECS should run. Override in terraform.tfvars."
  type        = string
  # Default points at the image published from this repo's CI pipeline on GHCR.
  # Replace with your own public image if you fork the repo.
  default = "ghcr.io/prashamtated/simpletimeservice:latest"
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8080
}

variable "listener_port" {
  description = "Public port the ALB listens on."
  type        = number
  default     = 80
}

variable "desired_count" {
  description = "Initial Fargate task count."
  type        = number
  default     = 2
}

variable "task_cpu" {
  type    = number
  default = 256
}

variable "task_memory" {
  type    = number
  default = 512
}

variable "enable_autoscaling" {
  type    = bool
  default = true
}
