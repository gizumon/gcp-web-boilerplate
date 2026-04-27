terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

locals {
  service_full_name = "${var.service_name}-${var.environment}"
  filter_base       = "resource.type = \"cloud_run_revision\" AND resource.labels.service_name = \"${local.service_full_name}\""
}

# -------------------------------------------------------------------
# Monitoring Dashboard
# -------------------------------------------------------------------
resource "google_monitoring_dashboard" "main" {
  count = var.enable_dashboard ? 1 : 0

  project        = var.project_id
  dashboard_json = jsonencode({
    displayName = "Cloud Run: ${local.service_full_name}"
    mosaicLayout = {
      columns = 12
      tiles = [
        # Row 1: Traffic overview
        {
          width  = 4
          height = 4
          widget = {
            title = "Request Count"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 4
          width  = 4
          height = 4
          widget = {
            title = "Request Latency (ms)"
            xyChart = {
              dataSets = [
                {
                  timeSeriesQuery = {
                    timeSeriesFilter = {
                      filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_latencies\""
                      aggregation = {
                        alignmentPeriod  = "60s"
                        perSeriesAligner = "ALIGN_DELTA"
                        crossSeriesReducer = "REDUCE_PERCENTILE_50"
                        groupByFields    = ["resource.labels.service_name"]
                      }
                    }
                  }
                  plotType   = "LINE"
                  legendTemplate = "P50"
                  minAlignmentPeriod = "60s"
                },
                {
                  timeSeriesQuery = {
                    timeSeriesFilter = {
                      filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_latencies\""
                      aggregation = {
                        alignmentPeriod  = "60s"
                        perSeriesAligner = "ALIGN_DELTA"
                        crossSeriesReducer = "REDUCE_PERCENTILE_95"
                        groupByFields    = ["resource.labels.service_name"]
                      }
                    }
                  }
                  plotType   = "LINE"
                  legendTemplate = "P95"
                  minAlignmentPeriod = "60s"
                },
                {
                  timeSeriesQuery = {
                    timeSeriesFilter = {
                      filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_latencies\""
                      aggregation = {
                        alignmentPeriod  = "60s"
                        perSeriesAligner = "ALIGN_DELTA"
                        crossSeriesReducer = "REDUCE_PERCENTILE_99"
                        groupByFields    = ["resource.labels.service_name"]
                      }
                    }
                  }
                  plotType   = "LINE"
                  legendTemplate = "P99"
                  minAlignmentPeriod = "60s"
                }
              ]
            }
          }
        },
        {
          xPos   = 8
          width  = 4
          height = 4
          widget = {
            title = "5xx Error Rate (%)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilterRatio = {
                    numerator = {
                      filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\" AND metric.labels.response_code_class = \"5xx\""
                      aggregation = {
                        alignmentPeriod    = "60s"
                        perSeriesAligner   = "ALIGN_RATE"
                        crossSeriesReducer = "REDUCE_SUM"
                        groupByFields      = ["resource.labels.service_name"]
                      }
                    }
                    denominator = {
                      filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\""
                      aggregation = {
                        alignmentPeriod    = "60s"
                        perSeriesAligner   = "ALIGN_RATE"
                        crossSeriesReducer = "REDUCE_SUM"
                        groupByFields      = ["resource.labels.service_name"]
                      }
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        # Row 2: Resource utilization
        {
          yPos   = 4
          width  = 4
          height = 4
          widget = {
            title = "CPU Utilization (%)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/cpu/utilizations\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_DELTA"
                      crossSeriesReducer = "REDUCE_PERCENTILE_95"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 4
          yPos   = 4
          width  = 4
          height = 4
          widget = {
            title = "Memory Utilization (%)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/memory/utilizations\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_DELTA"
                      crossSeriesReducer = "REDUCE_PERCENTILE_95"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 8
          yPos   = 4
          width  = 4
          height = 4
          widget = {
            title = "Instance Count"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/instance_count\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_MEAN"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        # Row 3: Startup & network
        {
          yPos   = 8
          width  = 4
          height = 4
          widget = {
            title = "Startup Latency P95 (ms)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/startup_latencies\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_DELTA"
                      crossSeriesReducer = "REDUCE_PERCENTILE_95"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 4
          yPos   = 8
          width  = 4
          height = 4
          widget = {
            title = "Network Received (bytes/s)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/network/received_bytes_count\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 8
          yPos   = 8
          width  = 4
          height = 4
          widget = {
            title = "Network Sent (bytes/s)"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/network/sent_bytes_count\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["resource.labels.service_name"]
                    }
                  }
                }
                plotType   = "LINE"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        # Row 4: HTTP response breakdown
        {
          yPos   = 12
          width  = 6
          height = 4
          widget = {
            title = "HTTP 2xx/3xx Requests"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\" AND metric.labels.response_code_class != \"4xx\" AND metric.labels.response_code_class != \"5xx\""
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["metric.labels.response_code_class"]
                    }
                  }
                }
                plotType   = "STACKED_BAR"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        },
        {
          xPos   = 6
          yPos   = 12
          width  = 6
          height = 4
          widget = {
            title = "HTTP 4xx/5xx Errors"
            xyChart = {
              dataSets = [{
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\" AND (metric.labels.response_code_class = \"4xx\" OR metric.labels.response_code_class = \"5xx\")"
                    aggregation = {
                      alignmentPeriod    = "60s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["metric.labels.response_code_class"]
                    }
                  }
                }
                plotType   = "STACKED_BAR"
                minAlignmentPeriod = "60s"
              }]
            }
          }
        }
      ]
    }
  })
}

# -------------------------------------------------------------------
# Alert Policies
# -------------------------------------------------------------------
resource "google_monitoring_alert_policy" "high_error_rate" {
  count = var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - High Error Rate"
  combiner     = "OR"

  conditions {
    display_name = "5xx error rate > ${var.alert_error_rate_threshold}%"
    condition_threshold {
      filter          = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_count\" AND metric.labels.response_code_class = \"5xx\""
      duration        = "300s"
      comparison      = "COMPARISON_GT"
      threshold_value = var.alert_error_rate_threshold / 100

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["resource.labels.service_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }

  documentation {
    content   = "High 5xx error rate detected on ${local.service_full_name}. Investigate Cloud Run logs."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "high_latency" {
  count = var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - High Latency (P95)"
  combiner     = "OR"

  conditions {
    display_name = "P95 latency > ${var.alert_latency_threshold_ms}ms"
    condition_threshold {
      filter     = "${local.filter_base} AND metric.type = \"run.googleapis.com/request_latencies\""
      duration   = "300s"
      comparison = "COMPARISON_GT"
      threshold_value = var.alert_latency_threshold_ms

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_DELTA"
        cross_series_reducer = "REDUCE_PERCENTILE_95"
        group_by_fields      = ["resource.labels.service_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }

  documentation {
    content   = "High request latency (P95) detected on ${local.service_full_name}."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "high_cpu" {
  count = var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - High CPU Utilization"
  combiner     = "OR"

  conditions {
    display_name = "CPU utilization > ${var.alert_cpu_threshold}%"
    condition_threshold {
      filter     = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/cpu/utilizations\""
      duration   = "300s"
      comparison = "COMPARISON_GT"
      threshold_value = var.alert_cpu_threshold / 100

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_DELTA"
        cross_series_reducer = "REDUCE_PERCENTILE_95"
        group_by_fields      = ["resource.labels.service_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }
}

resource "google_monitoring_alert_policy" "high_memory" {
  count = var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - High Memory Utilization"
  combiner     = "OR"

  conditions {
    display_name = "Memory utilization > ${var.alert_memory_threshold}%"
    condition_threshold {
      filter     = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/memory/utilizations\""
      duration   = "300s"
      comparison = "COMPARISON_GT"
      threshold_value = var.alert_memory_threshold / 100

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_DELTA"
        cross_series_reducer = "REDUCE_PERCENTILE_95"
        group_by_fields      = ["resource.labels.service_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }
}

resource "google_monitoring_alert_policy" "instance_count_high" {
  count = var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - High Instance Count"
  combiner     = "OR"

  conditions {
    display_name = "Instance count > ${var.alert_instance_count_threshold}"
    condition_threshold {
      filter     = "${local.filter_base} AND metric.type = \"run.googleapis.com/container/instance_count\""
      duration   = "300s"
      comparison = "COMPARISON_GT"
      threshold_value = var.alert_instance_count_threshold

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_MEAN"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["resource.labels.service_name"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }
}

# -------------------------------------------------------------------
# Uptime Check
# -------------------------------------------------------------------
resource "google_monitoring_uptime_check_config" "main" {
  count = var.enable_uptime_check ? 1 : 0

  project      = var.project_id
  display_name = "${local.service_full_name} - Uptime Check"
  timeout      = "10s"
  period       = "60s"

  http_check {
    path         = var.health_check_path
    port         = 443
    use_ssl      = true
    validate_ssl = true
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = var.uptime_check_host
    }
  }
}

resource "google_monitoring_alert_policy" "uptime" {
  count = var.enable_uptime_check && var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - Uptime Failure"
  combiner     = "OR"

  conditions {
    display_name = "Uptime check failed"
    condition_threshold {
      filter     = "metric.type = \"monitoring.googleapis.com/uptime_check/check_passed\" AND metric.labels.check_id = \"${google_monitoring_uptime_check_config.main[0].uptime_check_id}\""
      duration   = "60s"
      comparison = "COMPARISON_GT"
      threshold_value = 1

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.*"]
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }
}

# -------------------------------------------------------------------
# Log-based Alert: Unhandled Exceptions
# -------------------------------------------------------------------
resource "google_logging_metric" "error_count" {
  count = var.enable_log_alerts ? 1 : 0

  project     = var.project_id
  name        = "${local.service_full_name}-error-count"
  description = "Count of ERROR level logs for ${local.service_full_name}"
  filter      = "resource.type = \"cloud_run_revision\" AND resource.labels.service_name = \"${local.service_full_name}\" AND severity = \"ERROR\""

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "severity"
      value_type  = "STRING"
      description = "Log severity"
    }
  }

  label_extractors = {
    severity = "EXTRACT(severity)"
  }
}

resource "google_monitoring_alert_policy" "log_errors" {
  count = var.enable_log_alerts && var.enable_alerts ? 1 : 0

  project      = var.project_id
  display_name = "[${var.environment}] ${var.service_name} - Log Error Spike"
  combiner     = "OR"

  conditions {
    display_name = "Log errors > ${var.alert_log_error_threshold} per minute"
    condition_threshold {
      filter     = "metric.type = \"logging.googleapis.com/user/${google_logging_metric.error_count[0].name}\""
      duration   = "60s"
      comparison = "COMPARISON_GT"
      threshold_value = var.alert_log_error_threshold

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }

      trigger {
        count = 1
      }
    }
  }

  notification_channels = var.notification_channels
  alert_strategy {
    auto_close = "1800s"
  }
}
