###############################################################################
# Default values used by `terraform apply` when no -var flags are supplied.
#
# Override anything here from the CLI, an env var (TF_VAR_xxx), or a custom
# *.auto.tfvars file kept outside version control.
###############################################################################

project    = "simpletimeservice"
owner      = "devops-challenge"
aws_region = "us-east-1"

vpc_cidr       = "10.42.0.0/16"
azs            = ["us-east-1a", "us-east-1b"]
one_nat_per_az = false

# Replace with the image built from ./app and pushed to your public registry.
# The image published from this repo's GitHub Actions pipeline (GHCR) is a sensible default.
container_image = "ghcr.io/prashamtated/simpletimeservice:latest"
container_port  = 8080
listener_port   = 80

desired_count      = 2
task_cpu           = 256
task_memory        = 512
enable_autoscaling = true
