provider "aws" {
  region = var.region
  default_tags {
    tags = merge({ Project = var.project_name, Environment = var.profile_name, ManagedBy = "Terraform" }, var.extra_tags)
  }
}
