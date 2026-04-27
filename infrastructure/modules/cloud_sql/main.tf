terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

# -------------------------------------------------------------------
# Cloud SQL Instance
# -------------------------------------------------------------------
resource "google_sql_database_instance" "main" {
  project          = var.project_id
  name             = "${var.service_name}-${var.environment}-db"
  region           = var.region
  database_version = var.database_version

  settings {
    tier              = var.tier
    availability_type = var.availability_type
    disk_autoresize   = true
    disk_size         = var.disk_size_gb

    backup_configuration {
      enabled                        = var.backup_enabled
      start_time                     = var.backup_start_time
      point_in_time_recovery_enabled = var.point_in_time_recovery
      transaction_log_retention_days = 7
      backup_retention_settings {
        retained_backups = 7
      }
    }

    ip_configuration {
      ipv4_enabled    = false
      private_network = var.private_network
      require_ssl     = true
    }

    maintenance_window {
      day          = var.maintenance_window_day
      hour         = var.maintenance_window_hour
      update_track = "stable"
    }

    insights_config {
      query_insights_enabled  = true
      query_string_length     = 1024
      record_application_tags = false
      record_client_address   = false
    }

    user_labels = {
      environment = var.environment
      service     = var.service_name
      managed_by  = "terraform"
    }
  }

  deletion_protection = var.deletion_protection
}

# -------------------------------------------------------------------
# Database
# -------------------------------------------------------------------
resource "google_sql_database" "main" {
  project  = var.project_id
  instance = google_sql_database_instance.main.name
  name     = var.database_name
  charset  = "UTF8"
}

# -------------------------------------------------------------------
# Database User
# -------------------------------------------------------------------
resource "google_sql_user" "main" {
  project  = var.project_id
  instance = google_sql_database_instance.main.name
  name     = var.database_user
  password = var.database_password
}

# -------------------------------------------------------------------
# Grant Cloud Run SA access to Cloud SQL
# -------------------------------------------------------------------
resource "google_project_iam_member" "cloud_run_sql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${var.cloud_run_service_account_email}"
}
