locals {
  ssh_public_key_path   = pathexpand(var.ssh_public_key_path)
  ssh_public_key_exists = fileexists(local.ssh_public_key_path)
}

resource "aws_key_pair" "admin" {
  for_each   = local.ssh_public_key_exists ? { admin = file(local.ssh_public_key_path) } : {}
  key_name   = "${var.project_name}-admin"
  public_key = each.value

  tags = {
    Name = "${var.project_name}-admin"
  }
}

# Jenkins controller and build agent host.
module "ci_host" {
  source = "./modules/host"

  name              = "${var.project_name}-ci-host"
  ami               = data.aws_ami.ubuntu.id
  instance_type     = var.ci_instance_type
  subnet_id         = aws_subnet.public.id
  security_group_id = aws_security_group.ci.id
  key_name          = local.ssh_public_key_exists ? aws_key_pair.admin["admin"].key_name : null
}

# Kubernetes application and monitoring host.
module "app_host" {
  source = "./modules/host"

  name              = "${var.project_name}-app-host"
  ami               = data.aws_ami.ubuntu.id
  instance_type     = var.app_instance_type
  subnet_id         = aws_subnet.public.id
  security_group_id = aws_security_group.app.id
  key_name          = local.ssh_public_key_exists ? aws_key_pair.admin["admin"].key_name : null
  instance_profile  = aws_iam_instance_profile.app.name
}
