output "dashboard_id" {
  description = "Monitoring dashboard ID"
  value       = var.enable_dashboard ? google_monitoring_dashboard.main[0].id : null
}

output "alert_policy_ids" {
  description = "Map of alert policy names to IDs"
  value = {
    high_error_rate    = var.enable_alerts ? google_monitoring_alert_policy.high_error_rate[0].name : null
    high_latency       = var.enable_alerts ? google_monitoring_alert_policy.high_latency[0].name : null
    high_cpu           = var.enable_alerts ? google_monitoring_alert_policy.high_cpu[0].name : null
    high_memory        = var.enable_alerts ? google_monitoring_alert_policy.high_memory[0].name : null
    instance_count     = var.enable_alerts ? google_monitoring_alert_policy.instance_count_high[0].name : null
    uptime             = (var.enable_uptime_check && var.enable_alerts) ? google_monitoring_alert_policy.uptime[0].name : null
    log_errors         = (var.enable_log_alerts && var.enable_alerts) ? google_monitoring_alert_policy.log_errors[0].name : null
  }
}

output "uptime_check_id" {
  description = "Uptime check ID"
  value       = var.enable_uptime_check ? google_monitoring_uptime_check_config.main[0].uptime_check_id : null
}
