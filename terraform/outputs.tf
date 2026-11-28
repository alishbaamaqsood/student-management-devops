output "app_url" {
  description = "URL to access the Student Management System"
  value       = "http://localhost:${var.app_external_port}"
}

output "app_container_name" {
  description = "Name of the application container"
  value       = docker_container.app.name
}

output "db_container_name" {
  description = "Name of the database container"
  value       = docker_container.db.name
}

output "network_name" {
  description = "Docker network connecting app and database"
  value       = docker_network.sms_network.name
}

output "db_volume_name" {
  description = "Persistent volume holding PostgreSQL data"
  value       = docker_volume.db_data.name
}

output "app_image" {
  description = "Application image that was built and deployed"
  value       = docker_image.app.name
}
