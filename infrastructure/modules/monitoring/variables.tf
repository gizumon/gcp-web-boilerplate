variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "service_name" {
  description = "Service/application name"
  type        = string
}

variable "environment" {
  description = "Environment name (stg, prod)"
  type        = string
}

# -------------------------------------------------------------------
# Feature Toggles
# -------------------------------------------------------------------
variable "enable_dashboard" {
  description = "Create a Cloud Monitoring dashboard"
  type        = bool
  default     = true
}

variable "enable_alerts" {
  description = "Create alert policies"
  type        = bool
  default     = false
}

variable "enable_uptime_check" {
  description = "Create an uptime check"
  type        = bool
  default     = false
}

variable "enable_log_alerts" {
  description = "Create log-based error metrics and alerts"
  type        = bool
  default     = false
}

# -------------------------------------------------------------------
# Alert Thresholds
# -------------------------------------------------------------------
variable "alert_error_rate_threshold" {
  description = "5xx error rate threshold (percentage, e.g. 5 = 5%)"
  type        = number
  default     = 5
}

variable "alert_latency_threshold_ms" {
  description = "P95 request latency threshold in milliseconds"
  type        = number
  default     = 3000
}

variable "alert_cpu_threshold" {
  description = "CPU utilization alert threshold (percentage)"
  type        = number
  default     = 90
}

variable "alert_memory_threshold" {
  description = "Memory utilization alert threshold (percentage)"
  type        = number
  default     = 90
}

variable "alert_instance_count_threshold" {
  description = "Instance count alert threshold"
  type        = number
  default     = 8
}

variable "alert_log_error_threshold" {
  description = "Log error count alert threshold per minute"
  type        = number
  default     = 10
}

# -------------------------------------------------------------------
# Notification
# -------------------------------------------------------------------
variable "notification_channels" {
  description = "List of notification channel resource names"
  type        = list(string)
  default     = []
}

# -------------------------------------------------------------------
# Uptime Check
# -------------------------------------------------------------------
variable "health_check_path" {
  description = "Health check path for uptime monitoring"
  type        = string
  default     = "/health"
}

variable "uptime_check_host" {
  description = "Hostname for uptime check (required when enable_uptime_check = true)"
  type        = string
  default     = ""
}
