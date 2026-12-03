locals {
  common_tags = {
    Environment = "Lab"
    Project     = "Azure-Governance"
    ManagedBy   = "Terraform"
    CostCenter  = "CloudLab"
  }
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# 1. Resource Group
resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

# 2. Passwordless Workload Identity (Least-Privilege Principal)
resource "azurerm_user_assigned_identity" "blob_reader" {
  name                = "id-blob-reader-lab"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.common_tags
}

# 3. Hardened Storage Account & Private Container
resource "azurerm_storage_account" "lab" {
  name                            = "stgovlab${random_string.suffix.result}"
  resource_group_name             = azurerm_resource_group.lab.name
  location                        = azurerm_resource_group.lab.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  default_to_oauth_authentication = true

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
  }

  tags = local.common_tags
}

resource "azurerm_storage_container" "private_data" {
  name                  = "audit-records"
  storage_account_id    = azurerm_storage_account.lab.id
  container_access_type = "private"
}

# 4. Scoped RBAC Assignment (Read-Only Data Plane Access)
resource "azurerm_role_assignment" "blob_reader" {
  scope                = azurerm_storage_account.lab.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azurerm_user_assigned_identity.blob_reader.principal_id
}

# 5. Centralized Audit Logging (Log Analytics + Storage Diagnostics)
resource "azurerm_log_analytics_workspace" "audit" {
  name                = "law-gov-audit-${random_string.suffix.result}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "blob_audit" {
  name                       = "diag-blob-audit"
  target_resource_id         = "${azurerm_storage_account.lab.id}/blobServices/default"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.audit.id

  enabled_log {
    category_group = "audit"
  }
}

# 6. Preventive Guardrail (Azure Policy: Require CostCenter Tag)
data "azurerm_policy_definition" "require_tag" {
  display_name = "Require a tag on resources"
}

resource "azurerm_resource_group_policy_assignment" "require_cost_center" {
  name                 = "require-costcenter-tag"
  resource_group_id    = azurerm_resource_group.lab.id
  policy_definition_id = data.azurerm_policy_definition.require_tag.id
  display_name         = "Require CostCenter Tag on Lab Resources"

  parameters = jsonencode({
    tagName = {
      value = "CostCenter"
    }
  })

  depends_on = [
    azurerm_storage_account.lab,
    azurerm_log_analytics_workspace.audit,
    azurerm_user_assigned_identity.blob_reader
  ]
}

# 7. FinOps Cost Control (Monthly Resource Group Budget)
resource "azurerm_consumption_budget_resource_group" "lab_budget" {
  name              = "budget-gov-lab-monthly"
  resource_group_id = azurerm_resource_group.lab.id
  amount            = var.monthly_budget_amount
  time_grain        = "Monthly"

  time_period {
    start_date = "2026-12-01T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 80.0
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
  }

  notification {
    enabled        = true
    threshold      = 100.0
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_emails = [var.alert_email]
  }
}
