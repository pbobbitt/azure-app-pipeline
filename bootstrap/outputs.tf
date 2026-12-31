output "azure_client_id" {
  description = "Client ID of the User Assigned Managed Identity"
  value       = azurerm_user_assigned_identity.main.client_id
}

output "azure_tenant_id" {
  description = "Azure Entra Tenant ID"
  value       = data.azurerm_subscription.current.tenant_id
}

output "azure_subscription_id" {
  description = "Azure Subscription ID"
  value       = data.azurerm_subscription.current.subscription_id
}
