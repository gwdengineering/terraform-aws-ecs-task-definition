data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_iam_role" "ecs_execution" {
  name = var.task.role_ecs_exec
}

data "aws_iam_role" "aws_access" {
  count = var.task.role_aws_access != null ? 1 : 0
  name  = var.task.role_aws_access
}
