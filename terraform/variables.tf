variable "docker_host" {
  description = "Docker daemon address (Windows: npipe:////./pipe/docker_engine, Linux/macOS: unix:///var/run/docker.sock)"
  type        = string
  default     = "npipe:////./pipe/docker_engine"
}

variable "environment" {
  description = "Deployment environment name, used as a prefix for all resources"
  type        = string
  default     = "dev"
}

variable "app_version" {
  description = "Version tag of the application image"
  type        = string
  default     = "1.0.0"
}

variable "app_external_port" {
  description = "Host port on which the application is exposed"
  type        = number
  default     = 8081

  validation {
    condition     = var.app_external_port > 1024 && var.app_external_port < 65536
    error_message = "Port must be between 1025 and 65535."
  }
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "studentdb"
}

# No defaults for credentials: values come from secrets.auto.tfvars (git-ignored)
variable "db_user" {
  description = "PostgreSQL username"
  type        = string
}

variable "db_password" {
  description = "PostgreSQL password"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 12
    error_message = "Database password must be at least 12 characters."
  }
}
