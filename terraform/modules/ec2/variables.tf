variable "aws_ami_id" {
      type = string
}

variable "instance_type" {
  type = string
}

variable "aws_subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "iam_instance_profile_name" {
  type = string
}

variable "ssh_key_pair_name" {
  type = string
}

variable "storage_size" {
    type = string
  
}

variable "instance_name" {
  type = string
}

variable "user_data" {
  type = string
}