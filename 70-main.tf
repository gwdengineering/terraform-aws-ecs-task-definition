resource "aws_ecs_task_definition" "this" {
  for_each = local.task_definitions

  family = var.family_name

  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"

  cpu    = tostring(each.value.cpu)
  memory = tostring(each.value.memory)

  execution_role_arn = data.aws_iam_role.ecs_execution.arn
  task_role_arn      = try(data.aws_iam_role.aws_access[0].arn, null)

  container_definitions = jsonencode([
    for name, cfg in each.value.containers : {
      name = name

      image = format("%s:%s", cfg.ecr_registry ? format("%s/%s", local.ecr_url, cfg.image_repo) : cfg.image_repo, cfg.image_tag)

      essential = try(cfg.container_essential, true)

      portMappings = cfg.port != null && try(tonumber(cfg.port), 0) > 0 ? [
        {
          containerPort = cfg.port
        }
      ] : []

      environment = [
        for k, v in cfg.env_vars : {
          name  = k
          value = tostring(v)
        }
      ]

      secrets = (
        length(coalesce(cfg.secret_vars, {})) > 0
        ) ? [
        for k, v in try(cfg.secret_vars, {}) : {
          name      = k
          valueFrom = format("%s:%s::", cfg.secrets_arn, tostring(v))
        }
      ] : []

      dockerLabels = try(cfg.docker_labels, null)

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-region        = local.aws.region
          awslogs-group         = format("/ecs/%s", var.family_name)
          awslogs-stream-prefix = "ecs"
          mode                  = "non-blocking"
        }
      }
    }
  ])

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  tags = {
    Name          = var.family_name
    resource-type = "ecs-task-definition"
  }
}
