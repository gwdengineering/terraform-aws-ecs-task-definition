output "arns" {
  description = "Task definition ARNs keyed by task definition name."
  value = {
    for name, def in aws_ecs_task_definition.this :
    name => def.arn
  }
}

output "revisions" {
  description = "Task definition revision numbers keyed by task definition name."
  value = {
    for name, def in aws_ecs_task_definition.this :
    name => def.revision
  }
}

output "qualified_arns" {
  description = "Fully qualified task definition ARNs keyed by task definition name."
  value = {
    for name, def in aws_ecs_task_definition.this :
    name => format("%s:%s", def.arn, def.revision)
  }
}
