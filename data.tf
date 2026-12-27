
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ecr_repository" "frontend" {
  name = var.ecr_repository_name
}

data "aws_ecr_image" "frontend" {
  repository_name = data.aws_ecr_repository.frontend.name
  image_tag       = var.image_tag
}



