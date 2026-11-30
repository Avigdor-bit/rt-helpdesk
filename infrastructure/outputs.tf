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
