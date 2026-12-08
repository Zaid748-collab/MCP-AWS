output "iam_role_arn" {
  value = aws_iam_role.ec2_instance.arn
}

output "instance_profile_name" {
  value = aws_iam_instance_profile.ec2.name

}
