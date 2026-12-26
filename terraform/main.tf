# Get available Availability Zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Custom VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.project_name}-vpc"
    Environment = var.environment
  }
}

# Two public subnets in separate Availability Zones
resource "aws_subnet" "public" {
  count = 2

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet("10.0.0.0/16", 8, count.index)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-public-subnet-${count.index + 1}"
    Environment = var.environment
  }
}

# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# Public route table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# Associate each public subnet with the route table
resource "aws_route_table_association" "public" {
  count = 2

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Security group for EC2 application deployments
resource "aws_security_group" "ec2_apps" {
  name        = "${var.project_name}-ec2-sg"
  description = "Security group for Flask and Express EC2 applications"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH access from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  ingress {
    description = "Express frontend"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Flask backend communication"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    self        = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

# Security group for Application Load Balancer
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Allow HTTP traffic to the Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

# Security group for ECS tasks
resource "aws_security_group" "ecs_tasks" {
  name        = "${var.project_name}-ecs-tasks-sg"
  description = "Allow application traffic from ALB and other ECS tasks"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Express frontend from ALB"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description     = "Flask backend from ALB"
    from_port       = 5000
    to_port         = 5000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description = "Flask backend communication between ECS tasks"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    self        = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ecs-tasks-sg"
  }
}

# ECR repository for Flask backend
resource "aws_ecr_repository" "flask" {
  name                 = "${var.project_name}-flask"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name        = "${var.project_name}-flask"
    Environment = var.environment
  }
}

# ECR repository for Express frontend
resource "aws_ecr_repository" "express" {
  name                 = "${var.project_name}-express"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name        = "${var.project_name}-express"
    Environment = var.environment
  }
}

# Ubuntu AMI for EC2 deployments
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Part 1: Single EC2 instance running Flask and Express
resource "aws_instance" "single" {
  count = var.deployment_mode == "single_ec2" ? 1 : 0

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.ec2_apps.id]
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/templates/single_ec2.sh.tftpl", {
    flask_app          = file("${path.module}/../flask-app/app.py")
    flask_requirements = file("${path.module}/../flask-app/requirements.txt")
    express_app        = file("${path.module}/../express-app/app.js")
    express_package    = file("${path.module}/../express-app/package.json")
  })

  user_data_replace_on_change = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  tags = {
    Name        = "${var.project_name}-single-ec2"
    Environment = var.environment
  }
}

# Part 2: Flask backend EC2 instance
resource "aws_instance" "flask" {
  count = var.deployment_mode == "dual_ec2" ? 1 : 0

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.ec2_apps.id]
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/templates/flask_ec2.sh.tftpl", {
    flask_app          = file("${path.module}/../flask-app/app.py")
    flask_requirements = file("${path.module}/../flask-app/requirements.txt")
  })

  user_data_replace_on_change = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  tags = {
    Name        = "${var.project_name}-flask-ec2"
    Environment = var.environment
  }
}

# Part 2: Express frontend EC2 instance
resource "aws_instance" "express" {
  count = var.deployment_mode == "dual_ec2" ? 1 : 0

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.public[1].id
  vpc_security_group_ids      = [aws_security_group.ec2_apps.id]
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/templates/express_ec2.sh.tftpl", {
    express_app      = file("${path.module}/../express-app/app.js")
    express_package  = file("${path.module}/../express-app/package.json")
    flask_private_ip = aws_instance.flask[0].private_ip
  })

  user_data_replace_on_change = true

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  tags = {
    Name        = "${var.project_name}-express-ec2"
    Environment = var.environment
  }

  depends_on = [aws_instance.flask]
}

# Part 3: ECS cluster
resource "aws_ecs_cluster" "main" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name = "${var.project_name}-cluster"

  tags = {
    Name        = "${var.project_name}-cluster"
    Environment = var.environment
  }
}

# IAM role for ECS task execution
resource "aws_iam_role" "ecs_task_execution" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name = "${var.project_name}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${var.project_name}-ecs-task-execution-role"
  }
}

# Attach ECS task execution policy
resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  role       = aws_iam_role.ecs_task_execution[count.index].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# CloudWatch log group for Flask
resource "aws_cloudwatch_log_group" "flask" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name              = "/ecs/${var.project_name}/flask"
  retention_in_days = 7
}

# CloudWatch log group for Express
resource "aws_cloudwatch_log_group" "express" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name              = "/ecs/${var.project_name}/express"
  retention_in_days = 7
}

# ECS task definition for Flask backend
resource "aws_ecs_task_definition" "flask" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  family                   = "${var.project_name}-flask"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"

  execution_role_arn = aws_iam_role.ecs_task_execution[0].arn

  container_definitions = jsonencode([
    {
      name      = "flask"
      image     = "${aws_ecr_repository.flask.repository_url}:v1"
      essential = true

      portMappings = [
        {
          containerPort = 5000
          hostPort      = 5000
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.flask[0].name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "flask"
        }
      }
    }
  ])

  tags = {
    Name = "${var.project_name}-flask-task"
  }
}

# ECS task definition for Express frontend
resource "aws_ecs_task_definition" "express" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  family                   = "${var.project_name}-express"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"

  execution_role_arn = aws_iam_role.ecs_task_execution[0].arn

  container_definitions = jsonencode([
    {
      name      = "express"
      image     = "${aws_ecr_repository.express.repository_url}:v1"
      essential = true

      portMappings = [
        {
          containerPort = 3000
          hostPort      = 3000
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "PORT"
          value = "3000"
        },
        {
          name  = "BACKEND_URL"
          value = "http://flask.task08.local:5000/api"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.express[0].name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "express"
        }
      }
    }
  ])

  tags = {
    Name = "${var.project_name}-express-task"
  }
}

# Private DNS namespace for ECS service discovery
resource "aws_service_discovery_private_dns_namespace" "main" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name = "task08.local"
  vpc  = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-service-discovery"
  }
}

# Cloud Map service for Flask
resource "aws_service_discovery_service" "flask" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name = "flask"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.main[0].id

    dns_records {
      ttl  = 10
      type = "A"
    }

    routing_policy = "MULTIVALUE"
  }

}

# Flask target group
resource "aws_lb_target_group" "flask" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name        = "${var.project_name}-flask-tg"
  port        = 5000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    enabled             = true
    path                = "/api"
    protocol            = "HTTP"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

# Express target group
resource "aws_lb_target_group" "express" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name        = "${var.project_name}-express-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
  }
}

# Internet-facing Application Load Balancer
resource "aws_lb" "main" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  tags = {
    Name = "${var.project_name}-alb"
  }
}

# HTTP listener: send default traffic to Express
resource "aws_lb_listener" "http" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  load_balancer_arn = aws_lb.main[0].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.express[0].arn
  }
}

# Route API requests to Flask
resource "aws_lb_listener_rule" "flask_api" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  listener_arn = aws_lb_listener.http[0].arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.flask[0].arn
  }

  condition {
    path_pattern {
      values = ["/api", "/api/*"]
    }
  }
}

# ECS Flask backend service
resource "aws_ecs_service" "flask" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name            = "${var.project_name}-flask-service"
  cluster         = aws_ecs_cluster.main[0].id
  task_definition = aws_ecs_task_definition.flask[0].arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = aws_subnet.public[*].id
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.flask[0].arn
    container_name   = "flask"
    container_port   = 5000
  }

  service_registries {
    registry_arn = aws_service_discovery_service.flask[0].arn
  }

  depends_on = [
    aws_iam_role_policy_attachment.ecs_task_execution,
    aws_lb_listener.http
  ]
}

# ECS Express frontend service
resource "aws_ecs_service" "express" {
  count = var.deployment_mode == "ecs" ? 1 : 0

  name            = "${var.project_name}-express-service"
  cluster         = aws_ecs_cluster.main[0].id
  task_definition = aws_ecs_task_definition.express[0].arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = aws_subnet.public[*].id
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.express[0].arn
    container_name   = "express"
    container_port   = 3000
  }

  depends_on = [
    aws_iam_role_policy_attachment.ecs_task_execution,
    aws_lb_listener.http
  ]
}
