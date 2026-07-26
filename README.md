# aws-ecs-task-definition

Creates an ECS task definition from a container specification.

## Usage

```hcl
module "ecs_task_definition" {
  source = "git::https://gitlab.com/dalziel-engineering/automation/iac/modules/aws-ecs-task-definition.git?ref=v0.1.0"

  family_name = # required
  repo_name = # required
  container_name = # required
  task_conf = # required
  task_defs = # required
}
```

## Requirements

| Name | Version |
|---|---|
| OpenTofu / Terraform | >= 1.10.0, < 2.0.0 |
| AWS provider | ~> 6.0 |

## Resources

- `aws_ecs_task_definition.this`

## Inputs

| Name | Description | Type | Required |
|---|---|---|---|
| `family_name` | Name of the task definition family | `string` | yes |
| `repo_name` | n/a | `string` | yes |
| `container_name` | n/a | `string` | yes |
| `task_conf` | Absolute path to the task conf template file. | `string` | yes |
| `task_defs` | Absolute path to task defs template file. | `string` | yes |
| `conf_values` | Additional key/value pair for templatefile() to render task templates. | `map(any)` | no |
| `task` | Task baseline configuration. | `object({` | no |

## Outputs

| Name | Description |
|---|---|
| `arns` | Task definition ARNs keyed by task definition name. |
| `revisions` | Task definition revision numbers keyed by task definition name. |
| `qualified_arns` | Fully qualified task definition ARNs keyed by task definition name. |

## Limitations

Provider configuration is supplied by the caller; this module declares its requirements
but configures no provider of its own.
