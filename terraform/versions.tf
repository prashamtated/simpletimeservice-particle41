terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      # v6+ is required for the `region` attribute on `data.aws_region`
      # used by the ecs-service module's awslogs configuration.
      version = ">= 6.0"
    }
  }

  # ---------------------------------------------------------------------------
  # Remote state backend (EXTRA CREDIT) — uncomment and fill in the bucket /
  # table names, then run `terraform init -migrate-state`. Kept commented so
  # `terraform apply` works out of the box with local state.
  # ---------------------------------------------------------------------------
  # backend "s3" {
  #   bucket         = "my-tfstate-bucket"
  #   key            = "simpletimeservice/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}
