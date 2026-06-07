terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  backend "local" {
    path = "C:/terraform-state/mcp-devops01/terraform.tfstate"
  }
}

provider "azurerm" {
  features {}

  client_id       = var.client_id
  client_secret   = var.client_secret
  tenant_id       = var.tenant_id
  subscription_id = var.subscription_id
}

# -----------------------------------------------
# Resource Group
# -----------------------------------------------
resource "azurerm_resource_group" "mcp_rg" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Environment = var.environment
    Project     = "MasterControlProgram"
    ManagedBy   = "Terraform"
    CreatedBy   = "AzureDevOps"
  }
}
