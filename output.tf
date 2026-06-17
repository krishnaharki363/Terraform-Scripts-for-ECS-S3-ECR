output "ECR_URL" {


  value = aws_ecr_repository.app.repository_url


}


output "ECS_CLUSTER" {


  value = aws_ecs_cluster.app.name


}


output "ECS_SERVICE" {


  value = aws_ecs_service.app.name


}