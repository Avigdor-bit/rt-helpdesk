resource "aws_key_pair" "admin" {
  key_name   = "${var.project_name}-admin"
  public_key = file(pathexpand(var.ssh_public_key_path))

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
  key_name          = aws_key_pair.admin.key_name
  instance_profile  = aws_iam_instance_profile.ci.name
}

# Kubernetes application and monitoring host.
module "app_host" {
  source = "./modules/host"

  name              = "${var.project_name}-app-host"
  ami               = data.aws_ami.ubuntu.id
  instance_type     = var.app_instance_type
  subnet_id         = aws_subnet.public.id
  security_group_id = aws_security_group.app.id
  key_name          = aws_key_pair.admin.key_name
  instance_profile  = aws_iam_instance_profile.app.name
}
