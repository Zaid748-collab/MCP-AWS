resource "aws_iam_role" "ec2_instance" {
  name = var.aws_iam_role_name
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{


      Effect = "Allow",
      Action = "sts:AssumeRole"
      Principal = {
        "Service" = "ec2.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_policy" "allow_ec2_access" {
  name = var.aws_iam_policy_name

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect   = "Allow",
      Action   = "s3:PutObject",
      Resource = "${var.aws_s3_bucket}/*" # may raise an error
    }]
  })
}

resource "aws_iam_role_policy_attachment" "role-policy-attachment" {
  role       = aws_iam_role.ec2_instance.name
  policy_arn = aws_iam_policy.allow_ec2_access.arn
}

resource "aws_iam_instance_profile" "ec2" {
  name = var.aws_instance_profile_name
  role = aws_iam_role.ec2_instance.id
}
