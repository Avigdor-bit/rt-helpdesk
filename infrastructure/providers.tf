provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "terraform"
      Region    = var.aws_region
    }
  }
}

# AWS Budgets is managed through its billing endpoint in us-east-1.
provider "aws" {
  alias  = "billing"
  region = "us-east-1"
}
