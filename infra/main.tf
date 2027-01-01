# Main Terraform configuration for the pipeline infrastructure

# Provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.0"
    }
  }

  # Backend configuration for storing Terraform state in Azure Storage (Must match the bootstrap module)
  backend "azurerm" {
    resource_group_name  = "rg-pipeline-bootstrap"
    storage_account_name = "stpipelinetfstate15528"
    container_name       = "pipeline-tfstate"
    key                  = "workload.terraform.tfstate"
  }
}

provider "azurerm" {
  # Configuration options
  features {}
}

provider "azuread" {
  # Configuration options
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-${var.app_name}-infra"
  location = "westus3"
  tags     = var.tags
}

resource "azurerm_service_plan" "main" {
  name                = "asp-${var.app_name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Linux"
  sku_name            = "B1"
  tags                = var.tags
}

data "azurerm_subscription" "current" {}

resource "azurerm_linux_web_app" "main" {
  name                = "webapp-${var.app_name}-pbobbitt"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_service_plan.main.location
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true
  tags                = var.tags

  site_config {
    always_on        = true
    app_command_line = "bash startup.sh"

    application_stack {
      python_version = "3.12"
    }
  }

  app_settings = {
    "SEARCH_THREADS"                           = "4"
    "DATA_DIR"                                 = "/home/data"
    "SCM_DO_BUILD_DURING_DEPLOYMENT"           = "true"
    "MICROSOFT_PROVIDER_AUTHENTICATION_SECRET" = azuread_application_password.webapp_auth.value
  }

  auth_settings_v2 {
    auth_enabled           = true
    unauthenticated_action = "RedirectToLoginPage"
    default_provider       = "azureactivedirectory"
    excluded_paths         = ["/health"] # Lets the pipeline check the app without signing in

    active_directory_v2 {
      client_id                  = azuread_application.webapp_auth.client_id
      tenant_auth_endpoint       = "https://login.microsoftonline.com/${data.azurerm_subscription.current.tenant_id}/v2.0"
      allowed_audiences          = ["api://${azuread_application.webapp_auth.client_id}"]
      client_secret_setting_name = "MICROSOFT_PROVIDER_AUTHENTICATION_SECRET"
    }

    login {
      token_store_enabled = true
    }
  }
}

data "azurerm_user_assigned_identity" "deployer" {
  name                = "github-actions_pipeline"
  resource_group_name = "rg-pipeline-bootstrap"
}

resource "azurerm_role_assignment" "web_app_deployer" {
  scope                = azurerm_linux_web_app.main.id
  role_definition_name = "Website Contributor"
  principal_id         = data.azurerm_user_assigned_identity.deployer.principal_id
}

resource "azuread_application" "webapp_auth" {
  display_name = "webapp-${var.app_name}-auth-v2"
  owners       = [data.azuread_client_config.current.object_id]

  web {
    redirect_uris = ["https://webapp-${var.app_name}-pbobbitt.azurewebsites.net/.auth/login/aad/callback"]

    implicit_grant {
      id_token_issuance_enabled = true
    }
  }
}

resource "azuread_service_principal" "webapp_sp" {
  client_id = azuread_application.webapp_auth.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

resource "azuread_application_password" "webapp_auth" {
  application_id = azuread_application.webapp_auth.id
  display_name   = "webapp-easy-auth-secret"
}

data "azuread_client_config" "current" {}
