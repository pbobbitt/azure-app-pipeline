# Provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
  }
}

provider "azurerm" {
  # Configuration options
  features {}
}

resource "azurerm_resource_group" "pipeline_bootstrap" {
  name     = "rg-pipeline-bootstrap"
  location = "westus3"
  tags     = var.tags
}

resource "azurerm_storage_account" "tfstate" {
  name                     = "stpipelinetfstate15528"
  resource_group_name      = azurerm_resource_group.pipeline_bootstrap.name
  location                 = azurerm_resource_group.pipeline_bootstrap.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  access_tier              = "Hot"
  tags                     = var.tags
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "pipeline-tfstate"
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

data "azurerm_subscription" "current" {}

# IAM
resource "azurerm_user_assigned_identity" "main" {
  location            = azurerm_resource_group.pipeline_bootstrap.location
  name                = "github-actions_pipeline"
  resource_group_name = azurerm_resource_group.pipeline_bootstrap.name
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "github_actions" {
  name                      = "github-actions-credential"
  user_assigned_identity_id = azurerm_user_assigned_identity.main.id
  audience                  = ["api://AzureADTokenExchange"]
  issuer                    = "https://token.actions.githubusercontent.com"
  subject                   = var.github_repo_subject
}

