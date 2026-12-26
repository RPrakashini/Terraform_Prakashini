variable "project_name" {
  description = "Project name used for AWS resources"
  type        = string
  default     = "task08"
}

variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-southeast-2"
}

variable "deployment_mode" {
  description = "Deployment configuration: single_ec2, dual_ec2, or ecs"
  type        = string
  default     = "single_ec2"

  validation {
    condition = contains(
      ["single_ec2", "dual_ec2", "ecs", "none"],
      var.deployment_mode
    )
    error_message = "Choose single_ec2, dual_ec2, or ecs."
  }
}

variable "instance_type" {
  description = "EC2 instance type for EC2 deployment modes"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Existing EC2 key pair name"
  type        = string
  default     = "task08-key"
}

variable "ssh_allowed_cidr" {
  description = "Your public IP address in CIDR notation for SSH"
  type        = string
  default     = "49.37.226.162/32"
}

variable "environment" {
  description = "Environment tag"
  type        = string
  default     = "dev"
}
