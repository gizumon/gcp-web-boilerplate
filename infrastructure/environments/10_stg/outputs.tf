output "service_url" {
  description = "Cloud Run service URL"
  value       = module.cloud_run.service_url
}

output "service_name" {
  description = "Cloud Run service name"
  value       = module.cloud_run.service_name
}

output "dns_cname_target" {
  description = "DNS CNAME target for custom domain"
  value       = module.cloud_run.dns_cname_target
}

output "dashboard_id" {
  description = "Monitoring dashboard ID"
  value       = module.monitoring.dashboard_id
}
