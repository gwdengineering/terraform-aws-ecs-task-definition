locals {
  aws = {
    account_id = data.aws_caller_identity.current.account_id
    region     = data.aws_region.current.region
  }

  // -- Task Definition --------

  ecr_url = format("%s.dkr.ecr.%s.amazonaws.com", local.aws.account_id, local.aws.region)

  base_env_values = { # provide known values
    container_name = var.container_name
    region         = local.aws.region
  }

  // -- Task Configuration --------

  template_values = merge(local.base_env_values, var.conf_values)

  # fill templates and decode
  task_conf = yamldecode(templatefile(var.task_conf, local.template_values))
  task_defs = nonsensitive(yamldecode(templatefile(var.task_defs, local.template_values)))


  // -- Baseline --------

  # These values are used for all task def versions, unless explicitly overridden.

  baseline = {
    containers = {
      for name, cfg in try(local.task_conf.containers, {}) : name => {
        image_repo = try(cfg.image_repo, var.repo_name)
        port       = try(cfg.port, var.task.port, null)

        ecr_registry        = try(cfg.ecr_registry, var.task.ecr_registry)
        container_essential = try(cfg.container_essential, true)


        env_vars      = try(cfg.env_vars, {})
        docker_labels = try(cfg.docker_labels, null)
        secret_vars   = try(cfg.secret_vars, null)
        secrets_arn   = try(cfg.secrets_arn, null)
      }
    }
  }

  task_definitions = {
    for task_def_name, task_def in local.task_defs : task_def_name => {
      cpu    = try(task_def.cpu, var.task.cpu)
      memory = try(task_def.memory, var.task.memory)

      containers = {
        for container, _ in merge(local.baseline.containers, try(task_def.containers, {})) : container =>
        merge(
          try(local.baseline.containers[container], {}),
          try(task_def.containers[container], {}),
          {
            env_vars = {
              for k, v in merge(
                try(local.baseline.containers[container].env_vars, {}),
                try(task_def.containers[container].env_vars, {})
              ) : k => v if v != "__REMOVE__"
            }
            secret_vars = {
              for k, v in merge(
                try(local.baseline.containers[container].secret_vars, {}),
                try(task_def.containers[container].secret_vars, {})
              ) : k => v if v != "__REMOVE__"
            }
          }
        )
      }
    }
  }

}
