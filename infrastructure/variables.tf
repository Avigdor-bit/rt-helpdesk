variable "aws_region" {
  description = "AWS region for the project infrastructure."
  type        = string
  default     = "il-central-1"
}

variable "project_name" {
  description = "Project name used in resource names and tags."
  type        = string
  default     = "rt-helpdesk"
}

variable "vpc_cidr" {
  description = "CIDR block for the project VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the single public subnet."
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Availability Zone for the project subnet."
  type        = string
  default     = null
}

variable "admin_cidr" {
  description = "Administrator public IPv4 CIDR. Use a single approved address, for example 203.0.113.10/32."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && can(regex("/32$", var.admin_cidr))
    error_message = "admin_cidr must be one approved IPv4 address in /32 form."
  }
}

variable "ssh_public_key_path" {
  description = "Path to the administrator's SSH public key. The private key is never uploaded."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"

  validation {
    condition     = fileexists(pathexpand(var.ssh_public_key_path))
    error_message = "The SSH public key file must exist before provisioning."
  }
}

variable "ci_instance_type" {
  description = "EC2 instance type for the Jenkins controller and build agent host."
  type        = string
  default     = "t3.medium"
}

variable "app_instance_type" {
  description = "EC2 instance type for the Kubernetes application host."
  type        = string
  default     = "t3.large"
}

variable "monthly_budget_usd" {
  description = "Monthly AWS cost budget in USD."
  type        = number
  default     = 5

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd must be greater than zero."
  }
}

variable "budget_notification_email" {
  description = "Email address that receives AWS Budgets actual-spend notifications."
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.budget_notification_email))
    error_message = "budget_notification_email must be a valid email address."
  }
}
