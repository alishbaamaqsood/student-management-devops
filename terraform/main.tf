# ---------------------------------------------------------------
# Infrastructure as Code - Student Management System (Task 5)
# Provisions on local Docker:
#   1. Private network      (docker_network)
#   2. Persistent DB volume (docker_volume)
#   3. PostgreSQL image + container
#   4. Application image (built from Dockerfile) + container
# ---------------------------------------------------------------

locals {
  prefix = "sms-${var.environment}"
}

# 1. Network
resource "docker_network" "sms_network" {
  name   = "${local.prefix}-network"
  driver = "bridge"
}

# 2. Volume for database persistence
resource "docker_volume" "db_data" {
  name = "${local.prefix}-db-data"
}

# 3. Database
resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_container" "db" {
  name    = "${local.prefix}-db"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  volumes {
    volume_name    = docker_volume.db_data.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name    = docker_network.sms_network.name
    aliases = ["db"]
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
    interval = "5s"
    timeout  = "3s"
    retries  = 10
  }
}

# 4. Application
resource "docker_image" "app" {
  name = "sms-app:tf-${var.app_version}"

  build {
    context    = "${path.module}/.."
    dockerfile = "Dockerfile"
    build_args = {
      APP_VERSION = var.app_version
    }
  }

  triggers = {
    source_hash = sha1(join("", [for f in fileset("${path.module}/../app", "**") : filesha1("${path.module}/../app/${f}")]))
  }
}

resource "docker_container" "app" {
  name    = "${local.prefix}-web"
  image   = docker_image.app.image_id
  restart = "unless-stopped"

  env = [
    "APP_VERSION=${var.app_version}",
    "DATABASE_URL=postgresql+psycopg2://${var.db_user}:${var.db_password}@db:5432/${var.db_name}",
  ]

  ports {
    internal = 5000
    external = var.app_external_port
  }

  networks_advanced {
    name = docker_network.sms_network.name
  }

  # The app retries its DB connection on startup, so ordering is enough here
  depends_on = [docker_container.db]
}
