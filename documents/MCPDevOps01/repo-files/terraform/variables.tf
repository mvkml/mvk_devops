variable "client_id" {
  description = "Azure Service Principal Client ID"
  type        = string
  sensitive   = true
}

variable "client_secret" {
  description = "Azure Service Principal Client Secret"
  type        = string
  sensitive   = true
}

variable "tenant_id" {
  description = "Azure Tenant ID"
  type        = string
  sensitive   = true
}

variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
  sensitive   = true
}

variable "resource_group_name" {
  description = "Name of the Azure Resource Group to create"
  type        = string
  default     = "rg-mcp-dev-01"
}

variable "location" {
  description = "Azure region where the Resource Group will be created"
  type        = string
  default     = "Central India"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "Dev"
}
