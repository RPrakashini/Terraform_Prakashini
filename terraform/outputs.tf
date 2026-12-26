# Part 1: Single EC2 deployment
output "single_ec2_instance_id" {
  description = "Single EC2 instance ID"
  value       = try(aws_instance.single[0].id, null)
}

output "single_ec2_public_ip" {
  description = "Single EC2 public IP"
  value       = try(aws_instance.single[0].public_ip, null)
}

output "single_ec2_public_dns" {
  description = "Single EC2 public DNS"
  value       = try(aws_instance.single[0].public_dns, null)
}

# Part 2: Dual EC2 deployment
output "flask_ec2_instance_id" {
  description = "Flask EC2 instance ID"
  value       = try(aws_instance.flask[0].id, null)
}

output "flask_ec2_private_ip" {
  description = "Flask EC2 private IP"
  value       = try(aws_instance.flask[0].private_ip, null)
}

output "flask_ec2_public_ip" {
  description = "Flask EC2 public IP"
  value       = try(aws_instance.flask[0].public_ip, null)
}

output "express_ec2_instance_id" {
  description = "Express EC2 instance ID"
  value       = try(aws_instance.express[0].id, null)
}

output "express_ec2_public_ip" {
  description = "Express EC2 public IP"
  value       = try(aws_instance.express[0].public_ip, null)
}

# ECR repositories
output "flask_ecr_repository_url" {
  description = "Flask ECR repository URL"
  value       = aws_ecr_repository.flask.repository_url
}

output "express_ecr_repository_url" {
  description = "Express ECR repository URL"
  value       = aws_ecr_repository.express.repository_url
}

# Part 3: ECS deployment
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = try(aws_ecs_cluster.main[0].name, null)
}

output "ecs_flask_service_name" {
  description = "ECS Flask service name"
  value       = try(aws_ecs_service.flask[0].name, null)
}

output "ecs_express_service_name" {
  description = "ECS Express service name"
  value       = try(aws_ecs_service.express[0].name, null)
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = try(aws_lb.main[0].dns_name, null)
}

# Network
output "vpc_id" {
  description = "Custom VPC ID"
  value       = aws_vpc.main.id
}
