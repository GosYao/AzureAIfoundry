output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "container_app_name" {
  value = azurerm_container_app.agent.name
}

output "container_app_url" {
  value = "https://${azurerm_container_app.agent.latest_revision_fqdn}"
}

output "acr_name" {
  value = azurerm_container_registry.main.name
}

output "acr_login_server" {
  value = azurerm_container_registry.main.login_server
}

output "foundry_resource_name" {
  value = azurerm_cognitive_account.ai_foundry.name
}

output "foundry_resource_endpoint" {
  value = azurerm_cognitive_account.ai_foundry.endpoint
}

output "foundry_project_endpoint" {
  value = "${azurerm_cognitive_account.ai_foundry.endpoint}api/projects/${azurerm_cognitive_account_project.agent.name}"
}

output "foundry_deployment_name" {
  value = azurerm_cognitive_deployment.chat.name
}

output "foundry_chat_completions_url" {
  value = "${azurerm_cognitive_account.ai_foundry.endpoint}openai/deployments/${azurerm_cognitive_deployment.chat.name}/chat/completions?api-version=2024-10-21"
}

output "fortiaigate_ai_flow_entry_path" {
  value = "/v1/azure-foundry/*"
}

output "fortiaigate_openai_base_url" {
  value = var.fortiaigate_base_url
}

output "storage_account_url" {
  value = azurerm_storage_account.reports.primary_blob_endpoint
}

output "reports_container_name" {
  value = azurerm_storage_container.reports.name
}

output "key_vault_name" {
  value = azurerm_key_vault.main.name
}
