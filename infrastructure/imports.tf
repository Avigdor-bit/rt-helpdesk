# REVIEW ONLY.
# These import blocks must not be applied until ownership and the final plan
# have been reviewed and explicit approval has been given.

import {
  to       = aws_vpc.project
  provider = aws.adoption
  id       = "vpc-0a7e9b9c4c5cd7221"
}

import {
  to       = aws_subnet.public
  provider = aws.adoption
  id       = "subnet-0e51e5a82b0ffc9e3"
}

import {
  to       = aws_internet_gateway.project
  provider = aws.adoption
  id       = "igw-091b0146d2d2ce829"
}

import {
  to       = aws_route_table.public
  provider = aws.adoption
  id       = "rtb-0af946218f4823850"
}

import {
  to       = aws_route_table_association.public
  provider = aws.adoption
  id       = "subnet-0e51e5a82b0ffc9e3/rtb-0af946218f4823850"
}

import {
  to       = aws_security_group.ci
  provider = aws.adoption
  id       = "sg-0307081a6c0b5bcfc"
}

import {
  to       = aws_security_group.app
  provider = aws.adoption
  id       = "sg-0a9e213e20cf3f233"
}

import {
  to       = aws_vpc_security_group_ingress_rule.ci_ssh_admin
  provider = aws.adoption
  id       = "sgr-04c5457b7789a54c0"
}

import {
  to       = aws_vpc_security_group_ingress_rule.ci_jenkins_admin
  provider = aws.adoption
  id       = "sgr-05a27975e244894e8"
}

import {
  to       = aws_vpc_security_group_egress_rule.ci_all_ipv4
  provider = aws.adoption
  id       = "sgr-039f9954a902a7ab0"
}

import {
  to       = aws_vpc_security_group_ingress_rule.app_ssh_admin
  provider = aws.adoption
  id       = "sgr-04aacacae2e48d718"
}

import {
  to       = aws_vpc_security_group_ingress_rule.app_ssh_ci
  provider = aws.adoption
  id       = "sgr-05ef3b85afcda1435"
}

import {
  to       = aws_vpc_security_group_egress_rule.app_all_ipv4
  provider = aws.adoption
  id       = "sgr-0c6f9734e5a5f5d26"
}

import {
  to       = aws_s3_bucket.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_s3_bucket_ownership_controls.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_s3_bucket_versioning.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_s3_bucket_server_side_encryption_configuration.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_s3_bucket_public_access_block.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_s3_bucket_lifecycle_configuration.backup
  provider = aws.adoption
  id       = "rt-helpdesk-backups-391924456595-ilc1"
}

import {
  to       = aws_iam_role.app
  provider = aws.adoption
  id       = "rt-helpdesk-app-host"
}

import {
  to       = aws_iam_instance_profile.app
  provider = aws.adoption
  id       = "rt-helpdesk-app-host"
}

import {
  to       = aws_iam_role_policy.backup
  provider = aws.adoption
  id       = "rt-helpdesk-app-host:backup-rw"
}

import {
  to       = aws_iam_role_policy.ecr_pull
  provider = aws.adoption
  id       = "rt-helpdesk-app-host:ecr-pull"
}
