# Monitoring Module - Application Insights and Log Analytics

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "enable_monitoring" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}

locals {
  resource_prefix = "${var.project_name}-${var.environment}"
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "main" {
  count               = var.enable_monitoring ? 1 : 0
  name                = "${local.resource_prefix}-law"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.environment == "prod" ? 90 : 30
  
  tags = var.tags
}

# Application Insights
resource "azurerm_application_insights" "main" {
  count               = var.enable_monitoring ? 1 : 0
  name                = "${local.resource_prefix}-ai"
  location            = var.location
  resource_group_name = var.resource_group_name
  application_type    = "web"
  
  workspace_id = azurerm_log_analytics_workspace.main[0].id
  
  tags = var.tags
}

# Log Analytics Alert Rule for high error rate
resource "azurerm_monitor_metric_alert" "app_insights_failures" {
  count               = var.enable_monitoring ? 1 : 0
  name                = "${local.resource_prefix}-ai-failures-alert"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_application_insights.main[0].id]
  description         = "Alert when failure rate exceeds 5%"
  enabled             = true
  
  criteria {
    metric_name      = "requests/failed"
    metric_namespace = "microsoft.insights/components"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 5
  }
  
  window_size = "PT5M"
  frequency   = "PT1M"
}

# Diagnostic Setting for Application Insights
resource "azurerm_monitor_diagnostic_setting" "app_insights" {
  count                      = var.enable_monitoring ? 1 : 0
  name                       = "${local.resource_prefix}-ai-diagnostic"
  target_resource_id         = azurerm_application_insights.main[0].id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main[0].id
  
  enabled_log {
    category = "AppTraces"
    enabled  = true
  }
}

# Outputs
output "app_insights_id" {
  value = try(azurerm_application_insights.main[0].id, "")
}

output "app_insights_instrumentation_key" {
  value     = try(azurerm_application_insights.main[0].instrumentation_key, "")
  sensitive = true
}

output "app_insights_connection_string" {
  value     = try(azurerm_application_insights.main[0].connection_string, "")
  sensitive = true
}

output "log_analytics_workspace_id" {
  value = try(azurerm_log_analytics_workspace.main[0].id, "")
}

output "log_analytics_workspace_name" {
  value = try(azurerm_log_analytics_workspace.main[0].name, "")
}

output "log_analytics_customer_id" {
  value     = try(azurerm_log_analytics_workspace.main[0].workspace_id, "")
  sensitive = true
}

output "log_analytics_primary_key" {
  value     = try(azurerm_log_analytics_workspace.main[0].primary_shared_key, "")
  sensitive = true
}
