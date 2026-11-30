provider "aws" {
  region = "il-central-1"

  default_tags {
    tags = {
      Project   = local.project
      ManagedBy = "terraform"
      Region    = "il-central-1"
    }
  }
}


# Import existing AWS infrastructure without applying default tags.
provider "aws" {
  alias  = "adoption"
  region = "il-central-1"
}
