# RT Helpdesk infrastructure root module.
# Adopts the existing network, security groups, backup bucket and IAM
# resources, and defines the CI and application EC2 hosts.
locals {
  project = "rt-helpdesk"
}
