variable "family_name" {
  description = "Name of the task definition family"
  type        = string
  nullable    = false
}

variable "repo_name" {
  type     = string
  nullable = false
}

variable "container_name" {
  type     = string
  nullable = false
}


variable "task_conf" {
  description = "Absolute path to the task conf template file."
  type        = string

  validation {
    condition     = fileexists(var.task_conf)
    error_message = "task_conf path does not exist."
  }
  nullable = false
}

variable "task_defs" {
  description = "Absolute path to task defs template file."
  type        = string

  validation {
    condition     = fileexists(var.task_defs)
    error_message = "task_defs path does not exist."
  }
  nullable = false
}

variable "conf_values" {
  description = "Additional key/value pair for templatefile() to render task templates."
  type        = map(any)
  default     = {}
  nullable    = false
}


variable "task" {
  description = "Task baseline configuration."

  type = object({
    cpu             = optional(number, 256)
    memory          = optional(number, 512)
    port            = optional(number, 8080)
    role_ecs_exec   = optional(string, "ecsTaskExecutionRole")
    role_aws_access = optional(string)

    ecr_registry = optional(bool, true)

    # db = optional(object({
    #   table_name      = optional(string)
    #   port            = optional(number, 5432)
    #   max_pool_size   = optional(number, 100)
    #   timeout         = optional(number, 120)
    #   command_timeout = optional(number, 240)
    # }), {})
  })

  default = {}

  validation {
    condition     = contains([256, 512, 1024, 2048, 4096, 8192, 16384], var.task.cpu)
    error_message = "task.cpu must be one of 256, 512, 1024, 2048, 4096, 8192, 16384."
  }

  validation {
    condition     = length(var.task.role_ecs_exec) > 0
    error_message = "task.role_ecs_exec must not be empty."
  }
  nullable = false
}
