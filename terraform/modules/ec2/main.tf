resource "aws_instance" "this" {
  ami                         = var.aws_ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.aws_subnet_id
  vpc_security_group_ids      = [var.security_group_id]
  iam_instance_profile        = var.iam_instance_profile_name
  key_name                    = var.ssh_key_pair_name
  associate_public_ip_address = true
  user_data                   = var.user_data

  root_block_device {
    volume_size           = var.storage_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name = var.instance_name
  }
}
