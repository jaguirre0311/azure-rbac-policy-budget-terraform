variable "location" {
  description = "Azure region for governance lab resources"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
  default     = "rg-azure-governance-lab"
}

variable "alert_email" {
  description = "Email address for Azure Cost Management budget alerts"
  type        = string
}

variable "monthly_budget_amount" {
  description = "Monthly spending threshold in USD"
  type        = number
  default     = 10
}
