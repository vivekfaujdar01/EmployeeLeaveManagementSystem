
variable "aws_region" {
  description = "AWS region for WorkSphere infrastructure"
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "AWS CLI profile name configured with IAM credentials"
  type        = string
  default     = "worksphere"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "showcase"
}

variable "key_name" {
  description = "Existing AWS EC2 key pair"
  type        = string
  default     = "worksphere-ec2-key"
}

variable "ssh_private_key_path" {
  description = "Local path to the SSH private key"
  type        = string
  default     = "~/.ssh/worksphere-ec2"
}

variable "app_instance_type" {
  description = "WorkSphere application EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "nagios_instance_type" {
  description = "Nagios monitoring EC2 instance type"
  type        = string
  default     = "t3.micro"
}
