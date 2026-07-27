# aws-ecs-task-definition

Creates a set of Fargate task definitions in one family from two YAML
templates: a baseline container specification and a map of named variants that
override it. All variants share the family name and differ only where the
variant template says so.

## Usage

```hcl
module "checkout_task" {
  source = "git::https://gitlab.com/dalziel-engineering/automation/iac/modules/aws-ecs-task-definition.git?ref=v0.2.1"

  family_name    = "checkout"
  repo_name      = "checkout-api"
  container_name = "checkout-api"

  task_conf = "${path.module}/templates/task-conf.yaml"
  task_defs = "${path.module}/templates/task-defs.yaml"

  conf_values = {
    log_level = "info"
  }

  task = {
    cpu             = 512
    memory          = 1024
    port            = 8080
    role_ecs_exec   = "ecsTaskExecutionRole"
    role_aws_access = "checkout-task-role"
  }
}
```

`templates/task-conf.yaml`, the baseline shared by every variant:

```yaml
containers:
  ${container_name}:
    port: 8080
    ecr_registry: true
    container_essential: true
    env_vars:
      AWS_REGION: ${region}
      LOG_LEVEL: ${log_level}
```

`templates/task-defs.yaml`, one entry per task definition to create:

```yaml
blue:
  cpu: 512
  memory: 1024
  containers:
    checkout-api:
      image_tag: "1.4.0"

green:
  containers:
    checkout-api:
      image_tag: "1.5.0-rc1"
      env_vars:
        LOG_LEVEL: debug
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.10.0, < 2.0.0 |
| aws | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| aws | ~> 6.0 |

## Modules

No modules.

## Resources

- [`aws_ecs_task_definition.this`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition)

## Data Sources

- [`aws_caller_identity.current`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity)
- [`aws_iam_role.aws_access`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_role)
- [`aws_iam_role.ecs_execution`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_role)
- [`aws_region.current`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region)

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| conf_values | Additional key/value pair for templatefile() to render task templates | `map(any)` | `{}` | no |
| container_name | Name of the container within the task definition | `string` | n/a | yes |
| family_name | Name of the task definition family | `string` | n/a | yes |
| repo_name | Name of the ECR repository holding the container image | `string` | n/a | yes |
| task | Task baseline configuration | <pre>object({<br/>    cpu             = optional(number, 256)<br/>    memory          = optional(number, 512)<br/>    port            = optional(number, 8080)<br/>    role_ecs_exec   = optional(string, "ecsTaskExecutionRole")<br/>    role_aws_access = optional(string)<br/><br/>    ecr_registry = optional(bool, true)<br/>  })</pre> | `{}` | no |
| task_conf | Absolute path to the task conf template file | `string` | n/a | yes |
| task_defs | Absolute path to task defs template file | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| arns | Task definition ARNs keyed by task definition name |
| qualified_arns | Fully qualified task definition ARNs keyed by task definition name |
| revisions | Task definition revision numbers keyed by task definition name |
<!-- END_TF_DOCS -->

## Input Detail

### `task`

Baseline sizing and roles. Every attribute has a default, so the object may be
omitted entirely.

| Attribute         | Description                                                              | Default                   |
|-------------------|--------------------------------------------------------------------------|---------------------------|
| `cpu`             | Fargate CPU units. One of 256, 512, 1024, 2048, 4096, 8192, 16384         | `256`                     |
| `memory`          | Memory in MiB                                                             | `512`                     |
| `port`            | Default container port, used where a container sets none                  | `8080`                    |
| `role_ecs_exec`   | Name of an existing IAM role used as the task execution role              | `"ecsTaskExecutionRole"`  |
| `role_aws_access` | Name of an existing IAM role used as the task role. Omit for none         | `null`                    |
| `ecr_registry`    | Treats `image_repo` as an ECR repository in this account                  | `true`                    |

### `task_conf`

Path to the baseline YAML template. Only these container keys are read; any
other key in this file is discarded:

| Key                   | Description                                                     | Default            |
|-----------------------|-----------------------------------------------------------------|--------------------|
| `image_repo`          | Repository name                                                  | `repo_name`        |
| `port`                | Container port. `null` omits the port mapping                    | `task.port`        |
| `ecr_registry`        | Qualifies `image_repo` with this account's ECR registry          | `task.ecr_registry`|
| `container_essential` | Marks the container essential                                    | `true`             |
| `env_vars`            | Plain environment variables                                      | `{}`               |
| `docker_labels`       | Docker labels                                                    | `null`             |
| `secret_vars`         | Secret keys, mapped to JSON keys within `secrets_arn`            | `null`             |
| `secrets_arn`         | Secrets Manager ARN the `secret_vars` keys are read from         | `null`             |

### `task_defs`

Path to the variant YAML template. Each top-level key names one task definition
and becomes the key in every output map. A variant may set `cpu`, `memory`, and
a `containers` map whose entries override the baseline.

`image_tag` is required here, per container. The baseline template does not
carry it, so a variant that omits `image_tag` fails at plan time.

### `conf_values`

Extra values passed to `templatefile` when rendering both templates. The module
always supplies `container_name` and `region`; anything else a template
interpolates has to come from this map.

## Behaviour

- One `aws_ecs_task_definition` is created per top-level key in `task_defs`,
  all sharing `family_name`. The keys are the Terraform instance addresses, so
  renaming one destroys and recreates that task definition.
- A variant is merged over the baseline per container: variant keys win, and
  `env_vars` and `secret_vars` are merged key by key rather than replaced
  wholesale. The literal value `__REMOVE__` deletes an inherited key, which is
  the only way to unset a baseline variable.
- A container present in `task_defs` but absent from `task_conf` is created
  from the variant alone.
- The image is `<account>.dkr.ecr.<region>.amazonaws.com/<image_repo>:<image_tag>`
  when `ecr_registry` is true, and `<image_repo>:<image_tag>` when it is false,
  which is how a public or third-party registry is reached.
- `secret_vars` entries resolve to `<secrets_arn>:<key>::`, the Secrets Manager
  JSON key form. `secrets_arn` must be set on the same container.
- Logging is fixed: the `awslogs` driver, group `/ecs/<family_name>`, stream
  prefix `ecs`, non-blocking mode. The log group is not created here and must
  already exist, or tasks fail to start.
- The execution role and the optional task role are looked up by name, so both
  must exist before the first apply.
- The runtime platform is fixed to Linux on X86_64, the network mode to
  `awsvpc`, and compatibility to `FARGATE`.
- Every task definition is tagged `resource-type = "ecs-task-definition"`.

## Limitations

- `task_defs` is passed through `nonsensitive()` before use. A sensitive value
  reaching that template loses its marking and can appear in plan output. Keep
  secret material in Secrets Manager and reference it through `secret_vars`.
- There is no `tags` input. The single house tag is all a task definition gets.
- `task.memory` is not validated, and valid Fargate CPU and memory pairs are
  constrained. An unsupported combination passes validation and fails at apply.
- Only the container keys listed under `task_conf` above survive the baseline.
  Anything else, `mountPoints` or `healthCheck` for instance, is dropped
  silently unless set in `task_defs`.
- Volumes, EFS mounts, container health checks, ulimits, and Linux parameters
  are out of scope.
- ARM64 and Windows tasks cannot be expressed.
- `task_conf` and `task_defs` are validated with `fileexists`, so both paths
  must resolve at plan time. A path built from a value not known until apply
  cannot be used.

## Examples

This module ships no `example/` directory. The Usage section above shows both
templates in full.
