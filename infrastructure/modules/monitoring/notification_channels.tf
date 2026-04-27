# -------------------------------------------------------------------
# Notification Channels Examples
#
# Uncomment and configure one or more channels, then pass their IDs
# to the monitoring module via notification_channels variable.
#
# Example usage in environment main.tf:
#   notification_channels = [
#     google_monitoring_notification_channel.email.name,
#     google_monitoring_notification_channel.slack.name,
#   ]
# -------------------------------------------------------------------

# Email notification channel
# resource "google_monitoring_notification_channel" "email" {
#   project      = var.project_id
#   display_name = "${var.service_name} Alert Email"
#   type         = "email"
#   labels = {
#     email_address = "your-team@example.com"
#   }
# }

# Slack notification channel
# resource "google_monitoring_notification_channel" "slack" {
#   project      = var.project_id
#   display_name = "${var.service_name} Slack Alerts"
#   type         = "slack"
#   labels = {
#     channel_name = "#alerts"
#   }
#   sensitive_labels {
#     auth_token = "your-slack-bot-token"
#   }
# }

# PagerDuty notification channel
# resource "google_monitoring_notification_channel" "pagerduty" {
#   project      = var.project_id
#   display_name = "${var.service_name} PagerDuty"
#   type         = "pagerduty"
#   sensitive_labels {
#     service_key = "your-pagerduty-service-key"
#   }
# }

# Webhook notification channel
# resource "google_monitoring_notification_channel" "webhook" {
#   project      = var.project_id
#   display_name = "${var.service_name} Webhook"
#   type         = "webhook_tokenauth"
#   labels = {
#     url = "https://your-webhook-endpoint.example.com/alert"
#   }
# }
