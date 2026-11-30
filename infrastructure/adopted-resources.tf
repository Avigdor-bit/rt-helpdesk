# Existing project network.
resource "aws_vpc" "project" {
  provider             = aws.adoption
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name      = "rt-helpdesk-vpc"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_subnet" "public" {
  provider                = aws.adoption
  vpc_id                  = aws_vpc.project.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "il-central-1a"
  map_public_ip_on_launch = true

  tags = {
    Name      = "rt-helpdesk-public"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_internet_gateway" "project" {
  provider = aws.adoption
  vpc_id   = aws_vpc.project.id

  tags = {
    Name      = "rt-helpdesk-igw"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_route_table" "public" {
  provider = aws.adoption
  vpc_id   = aws_vpc.project.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.project.id
  }

  tags = {
    Name      = "rt-helpdesk-public-rt"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_route_table_association" "public" {
  provider       = aws.adoption
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Security groups. Rules are separate resources below.
resource "aws_security_group" "ci" {
  provider    = aws.adoption
  name        = "rt-helpdesk-ci"
  description = "Jenkins controller + agent host"
  vpc_id      = aws_vpc.project.id

  tags = {
    Name      = "rt-helpdesk-ci-sg"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_security_group" "app" {
  provider    = aws.adoption
  name        = "rt-helpdesk-app"
  description = "kind cluster host"
  vpc_id      = aws_vpc.project.id

  tags = {
    Name      = "rt-helpdesk-app-sg"
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

# CI security-group rules.
resource "aws_vpc_security_group_ingress_rule" "ci_ssh_admin" {
  provider          = aws.adoption
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = "79.177.157.65/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH from administrator"
}

resource "aws_vpc_security_group_ingress_rule" "ci_jenkins_admin" {
  provider          = aws.adoption
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = "79.177.157.65/32"
  from_port         = 8080
  to_port           = 8080
  ip_protocol       = "tcp"
  description       = "Jenkins UI from administrator"
}

resource "aws_vpc_security_group_egress_rule" "ci_all_ipv4" {
  provider          = aws.adoption
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Application security-group rules.
resource "aws_vpc_security_group_ingress_rule" "app_ssh_admin" {
  provider          = aws.adoption
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "79.177.157.65/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH from administrator"
}

resource "aws_vpc_security_group_ingress_rule" "app_ssh_ci" {
  provider                     = aws.adoption
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.ci.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
  description                  = "SSH from CI host (kubectl / tunnels)"
}

resource "aws_vpc_security_group_egress_rule" "app_all_ipv4" {
  provider          = aws.adoption
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Existing backup bucket. No tags are applied because AWS reports no tag set.
resource "aws_s3_bucket" "backup" {
  provider      = aws.adoption
  bucket        = "rt-helpdesk-backups-391924456595-ilc1"
  force_destroy = false
}

resource "aws_s3_bucket_ownership_controls" "backup" {
  provider = aws.adoption
  bucket   = aws_s3_bucket.backup.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "backup" {
  provider = aws.adoption
  bucket   = aws_s3_bucket.backup.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backup" {
  provider = aws.adoption
  bucket   = aws_s3_bucket.backup.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }

    bucket_key_enabled       = false
    blocked_encryption_types = ["SSE-C"]
  }
}

resource "aws_s3_bucket_public_access_block" "backup" {
  provider                = aws.adoption
  bucket                  = aws_s3_bucket.backup.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backup" {
  provider = aws.adoption
  bucket   = aws_s3_bucket.backup.id

  transition_default_minimum_object_size = "all_storage_classes_128K"

  rule {
    id     = "expire-noncurrent"
    status = "Enabled"

    filter {
      prefix = ""
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  rule {
    id     = "helpdesk-current-expiration-14-days"
    status = "Enabled"

    filter {
      prefix = "backups/helpdesk/"
    }

    expiration {
      days = 14
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

# Existing application EC2 role and instance profile.
resource "aws_iam_role" "app" {
  provider             = aws.adoption
  name                 = "rt-helpdesk-app-host"
  path                 = "/"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_iam_instance_profile" "app" {
  provider = aws.adoption
  name     = "rt-helpdesk-app-host"
  path     = "/"
  role     = aws_iam_role.app.name

  tags = {
    Project   = "rt-helpdesk"
    ManagedBy = "terraform"
  }
}

resource "aws_iam_role_policy" "backup" {
  provider = aws.adoption
  name     = "backup-rw"
  role     = aws_iam_role.app.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "BucketLocation"
        Effect   = "Allow"
        Action   = "s3:GetBucketLocation"
        Resource = aws_s3_bucket.backup.arn
      },
      {
        Sid      = "ListHelpdeskBackupPrefix"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.backup.arn
        Condition = {
          StringLike = {
            "s3:prefix" = [
              "backups/helpdesk",
              "backups/helpdesk/*"
            ]
          }
        }
      },
      {
        Sid    = "UploadAndReadHelpdeskBackups"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.backup.arn}/backups/helpdesk/*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "ecr_pull" {
  provider = aws.adoption
  name     = "ecr-pull"
  role     = aws_iam_role.app.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ECRAuthorizationToken"
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Sid    = "PullHelpdeskRepository"
        Effect = "Allow"
        Action = [
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchCheckLayerAvailability"
        ]
        Resource = "arn:aws:ecr:il-central-1:391924456595:repository/rt-helpdesk"
      }
    ]
  })
}
