# RT Helpdesk infrastructure root module.
# This configuration provisions a new project VPC, subnet, routing,
# security groups, IAM resources, private backup bucket and two EC2 hosts.
locals {
  project = var.project_name
}
