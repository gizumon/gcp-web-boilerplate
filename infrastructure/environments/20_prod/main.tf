terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
  }
}

# project / region は _global-settings/settings.tf で定義。
# provider のフォールバックは gcloud config のアクティブプロジェクト。
# 全リソースに project = module.global.project_id を明示しているため問題ない。
provider "google" {}
provider "google-beta" {}

# -------------------------------------------------------------------
# 共通値 (_global-settings)
# -------------------------------------------------------------------
module "global" {
  source = "../../_global-settings"
}

# -------------------------------------------------------------------
# Cloud Run
# -------------------------------------------------------------------
module "cloud_run" {
  source = "../../modules/cloud_run"

  project_id   = module.global.project_id
  service_name = module.global.service_name
  environment  = "prod"
  region       = module.global.region

  container_image       = var.container_image
  container_port        = var.container_port
  service_account_email = module.global.cloud_run_sa_prod

  cpu_limit         = module.global.resource_profiles["medium"].cpu
  memory_limit      = module.global.resource_profiles["medium"].memory
  cpu_throttling    = true
  startup_cpu_boost = true

  min_instances = 1
  max_instances = 10
  concurrency   = 80

  health_check_path = var.health_check_path

  allow_unauthenticated = true

  env_vars        = var.env_vars
  secret_env_vars = var.secret_env_vars

  enable_domain_mapping = var.custom_domain != ""
  custom_domain         = var.custom_domain
}

# -------------------------------------------------------------------
# Monitoring
# -------------------------------------------------------------------
module "monitoring" {
  source = "../../modules/monitoring"

  project_id   = module.global.project_id
  service_name = module.global.service_name
  environment  = "prod"

  enable_dashboard    = true
  enable_alerts       = true
  enable_uptime_check = var.custom_domain != ""
  enable_log_alerts   = true

  uptime_check_host = var.custom_domain

  alert_error_rate_threshold     = 5
  alert_latency_threshold_ms     = 3000
  alert_cpu_threshold            = 90
  alert_memory_threshold         = 90
  alert_instance_count_threshold = 8

  notification_channels = var.notification_channels
}
