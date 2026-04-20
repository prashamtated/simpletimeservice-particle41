variable "project" {
  description = "Short project name used as a prefix for resource names/tags."
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "List of AZs to span. One public + one private subnet is created per AZ."
  type        = list(string)
}

variable "one_nat_per_az" {
  description = "If true, creates one NAT Gateway per AZ (HA but more expensive)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags to apply to every resource."
  type        = map(string)
  default     = {}
}
