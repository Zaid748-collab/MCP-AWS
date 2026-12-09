terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "eu-west-2"
}

resource "aws_s3_bucket" "medsecure-files-tf" {
  bucket              = "medsecure-files"
  bucket_namespace    = "global"
  force_destroy       = false
  object_lock_enabled = false
  region              = "eu-west-2"
  tags                = {}

}

resource "aws_s3_bucket_public_access_block" "block_public_access" {
  bucket                  = aws_s3_bucket.medsecure-files-tf.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "s3_versioning" {
  bucket = aws_s3_bucket.medsecure-files-tf.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_ownership_controls" "name" {
  bucket = aws_s3_bucket.medsecure-files-tf.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

data "aws_iam_policy_document" "enforce_https" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.medsecure-files-tf.arn,
      "${aws_s3_bucket.medsecure-files-tf.arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

module "iam" {
  source = "./modules/iam"

  aws_iam_role_name         = "medsecure-ec2-role"
  aws_iam_policy_name       = "medsecure-s3-policy"
  aws_s3_bucket             = aws_s3_bucket.medsecure-files-tf.arn
  aws_instance_profile_name = "medsecure-instance-profile"
}

module "networking" {
  source = "./modules/networking"

  project_name      = "medsecure"
  vpc_cidr          = "10.0.0.0/16"
  subnet_cidr       = "10.0.1.0/24"
  availability_zone = "eu-west-2a"
  ssh_cidr          = var.ssh_cidr
  security_group_id = module.networking.security_group_id
}

module "ec2" {
  source = "./modules/ec2"

  aws_ami_id                = var.aws_ami_id
  instance_type             = "t3.small"
  aws_subnet_id             = module.networking.subnet_id
  security_group_id         = module.networking.security_group_id
  iam_instance_profile_name = module.iam.instance_profile_name
  ssh_key_pair_name         = var.ssh_key_pair_name
  storage_size              = 30
  instance_name             = "medsecure-ec2"
  user_data                 = file("${path.module}/modules/scripts/setup.sh")
}
