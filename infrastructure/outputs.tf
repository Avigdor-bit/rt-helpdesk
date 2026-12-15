output "vpc_id" {
  description = "ID of the project VPC."
  value       = aws_vpc.project.id
}

output "public_subnet_id" {
  description = "ID of the project public subnet."
  value       = aws_subnet.public.id
}

output "ci_host_public_ip" {
  description = "Public IPv4 address of the CI host."
  value       = module.ci_host.public_ip
}

output "ci_host_private_ip" {
  description = "Private IPv4 address of the CI host."
  value       = module.ci_host.private_ip
}

output "app_host_public_ip" {
  description = "Public IPv4 address of the application host."
  value       = module.app_host.public_ip
}

output "app_host_private_ip" {
  description = "Private IPv4 address of the application host."
  value       = module.app_host.private_ip
}

output "backup_bucket_name" {
  description = "Name of the Terraform-managed private backup bucket."
  value       = aws_s3_bucket.backup.id
}

output "monthly_budget_name" {
  description = "Name of the Terraform-managed monthly AWS budget."
  value       = aws_budgets_budget.monthly.name
}
