variable "name" {
  description = "Name prefix for all resources in this module."
  type        = string
}

variable "vpc_id" {
  description = "VPC to deploy into."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets for the ALB."
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnets for the ECS tasks."
  type        = list(string)
}

variable "container_image" {
  description = "Full container image reference (e.g. docker.io/user/repo:tag)."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8080
}

variable "listener_port" {
  description = "Public port exposed by the ALB."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "HTTP path used by the ALB + container healthcheck."
  type        = string
  default     = "/health"
}

variable "task_cpu" {
  description = "Fargate task CPU units (e.g. 256 = 0.25 vCPU)."
  type        = number
  default     = 256
}

variable "task_memory" {
  description = "Fargate task memory in MiB."
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "Container CPU architecture: X86_64 or ARM64."
  type        = string
  default     = "X86_64"
  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "desired_count" {
  description = "Initial desired task count. Autoscaling may override this later."
  type        = number
  default     = 2
}

variable "enable_autoscaling" {
  description = "Whether to attach an Application Auto Scaling target + CPU policy."
  type        = bool
  default     = true
}

variable "min_capacity" {
  type    = number
  default = 2
}

variable "max_capacity" {
  type    = number
  default = 6
}

variable "log_retention_days" {
  type    = number
  default = 14
}

variable "environment" {
  description = "Environment variables injected into the container."
  type        = map(string)
  default     = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}
