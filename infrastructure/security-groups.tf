resource "aws_security_group" "ci" {
  name        = "${var.project_name}-ci"
  description = "Jenkins controller and build agent host"
  vpc_id      = aws_vpc.project.id

  tags = {
    Name = "${var.project_name}-ci-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "ci_ssh_admin" {
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH from the administrator's approved IP"
}

resource "aws_vpc_security_group_ingress_rule" "ci_jenkins_admin" {
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = var.admin_cidr
  from_port         = 8080
  to_port           = 8080
  ip_protocol       = "tcp"
  description       = "Jenkins UI from the administrator's approved IP"
}

resource "aws_vpc_security_group_egress_rule" "ci_all_ipv4" {
  security_group_id = aws_security_group.ci.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Outbound access for package and image downloads"
}

resource "aws_security_group" "app" {
  name        = "${var.project_name}-app"
  description = "Kubernetes application and monitoring host"
  vpc_id      = aws_vpc.project.id

  tags = {
    Name = "${var.project_name}-app-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "app_ssh_admin" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH from the administrator's approved IP"
}

resource "aws_vpc_security_group_ingress_rule" "app_ssh_ci" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.ci.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
  description                  = "SSH from the CI host for deployment and tunnels"
}

resource "aws_vpc_security_group_egress_rule" "app_all_ipv4" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Outbound access for package and image downloads"
}
