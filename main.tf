########################################
# ECR Repository
########################################

resource "aws_ecr_repository" "app" {

  name = var.app_name

  image_scanning_configuration {
    scan_on_push = true
  }

}

########################################
# ECS Cluster
########################################

resource "aws_ecs_cluster" "app" {

  name = "${var.app_name}-cluster"

}

########################################
# IAM Role for ECS Task Execution
########################################

resource "aws_iam_role" "ecs_execution_role" {

  name = "${var.app_name}-ecs-execution-role"

  assume_role_policy = jsonencode({

    Version = "2012-10-17"

    Statement = [

      {
        Effect = "Allow"

        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }

    ]

  })

}

resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {

  role = aws_iam_role.ecs_execution_role.name

  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"

}

########################################
# Default VPC & Subnets
########################################

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

}

########################################
# Security Group
########################################

resource "aws_security_group" "ecs_sg" {

  name_prefix = "${var.app_name}-sg-"

  vpc_id = data.aws_vpc.default.id

  ingress {

    from_port   = var.container_port
    to_port     = var.container_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]

  }

  egress {

    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]

  }

}

########################################
# ECS Task Definition
########################################

resource "aws_ecs_task_definition" "app" {

  family                   = var.app_name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512

  execution_role_arn = aws_iam_role.ecs_execution_role.arn

  container_definitions = jsonencode([{

    name  = var.app_name
    image = "${aws_ecr_repository.app.repository_url}:latest"

    essential = true

    portMappings = [
      {
        containerPort = var.container_port
      }
    ]

  }])

}

########################################
# ECS Service
########################################

resource "aws_ecs_service" "app" {

  name            = "${var.app_name}-service"
  cluster         = aws_ecs_cluster.app.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {

    subnets         = data.aws_subnets.default.ids
    security_groups = [aws_security_group.ecs_sg.id]

    assign_public_ip = true

  }

}