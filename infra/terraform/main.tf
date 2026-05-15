data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 6
  lower   = true
  numeric = true
  special = false
  upper   = false
}

locals {
  suffix             = random_string.suffix.result
  foundry_name       = "aegisfoundry${local.suffix}"
  acr_name           = "aegisfoundryacr${local.suffix}"
  storage_name       = "aegisfoundryst${local.suffix}"
  key_vault_name     = "kv-aegis-${local.suffix}"
  log_workspace_name = "law-aegis-foundry-${local.suffix}"
  aca_env_name       = "cae-aegis-foundry-${local.suffix}"
  container_app_name = "ca-aegis-foundry-agent"

  common_tags = merge(
    {
      project     = "AegisShield"
      demo        = "AzureAIFoundry"
      owner       = "GosYao"
      cost-center = "azure-ai-demo"
    },
    var.tags,
  )
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = local.log_workspace_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.common_tags
}

resource "azurerm_container_registry" "main" {
  name                = local.acr_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.common_tags
}

resource "azurerm_storage_account" "reports" {
  name                     = local.storage_name
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = local.common_tags
}

resource "azurerm_storage_container" "reports" {
  name                  = "reports"
  storage_account_id    = azurerm_storage_account.reports.id
  container_access_type = "private"
}

resource "azurerm_key_vault" "main" {
  name                       = local.key_vault_name
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  tags                       = local.common_tags

  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    secret_permissions = [
      "Get",
      "List",
      "Set",
      "Delete",
      "Purge",
      "Recover",
    ]
  }
}

resource "azurerm_key_vault_secret" "fortiaigate_api_key" {
  name         = "fortiaigate-api-key"
  value        = var.fortiaigate_api_key
  key_vault_id = azurerm_key_vault.main.id
}

resource "azurerm_cognitive_account" "ai_foundry" {
  name                       = local.foundry_name
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  kind                       = "AIServices"
  sku_name                   = "S0"
  custom_subdomain_name      = local.foundry_name
  project_management_enabled = true
  local_auth_enabled         = true
  tags                       = local.common_tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_cognitive_account_project" "agent" {
  name                 = var.foundry_project_name
  cognitive_account_id = azurerm_cognitive_account.ai_foundry.id
  location             = azurerm_resource_group.main.location

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_cognitive_deployment" "chat" {
  name                 = var.foundry_deployment_name
  cognitive_account_id = azurerm_cognitive_account.ai_foundry.id

  sku {
    name     = var.foundry_deployment_sku
    capacity = var.foundry_deployment_capacity
  }

  model {
    format  = "OpenAI"
    name    = var.foundry_model_name
    version = var.foundry_model_version
  }
}

resource "azurerm_key_vault_secret" "foundry_api_key" {
  name         = "azure-foundry-api-key"
  value        = azurerm_cognitive_account.ai_foundry.primary_access_key
  key_vault_id = azurerm_key_vault.main.id
}

resource "azurerm_container_app_environment" "main" {
  name                       = local.aca_env_name
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  tags                       = local.common_tags
}

resource "azurerm_container_app" "agent" {
  name                         = local.container_app_name
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Single"
  tags                         = local.common_tags

  identity {
    type = "SystemAssigned"
  }

  secret {
    name  = "openai-api-key"
    value = var.fortiaigate_api_key
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    transport        = "auto"

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0
    max_replicas = 2

    container {
      name   = "agent"
      image  = var.container_image
      cpu    = 0.5
      memory = "1.0Gi"

      env {
        name  = "OPENAI_BASE_URL"
        value = var.fortiaigate_base_url
      }

      env {
        name        = "OPENAI_API_KEY"
        secret_name = "openai-api-key"
      }

      env {
        name  = "OPENAI_MODEL"
        value = var.foundry_deployment_name
      }

      env {
        name  = "AZURE_STORAGE_ACCOUNT_URL"
        value = azurerm_storage_account.reports.primary_blob_endpoint
      }

      env {
        name  = "AZURE_STORAGE_CONTAINER"
        value = azurerm_storage_container.reports.name
      }

      env {
        name  = "ENVIRONMENT"
        value = "azure"
      }
    }
  }
}

resource "azurerm_role_assignment" "agent_storage_reader" {
  scope                = azurerm_storage_account.reports.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azurerm_container_app.agent.identity[0].principal_id
}

resource "azurerm_role_assignment" "agent_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_container_app.agent.identity[0].principal_id
}

resource "azurerm_consumption_budget_resource_group" "main" {
  name              = "budget-aegis-foundry-demo"
  resource_group_id = azurerm_resource_group.main.id
  amount            = var.monthly_budget_amount
  time_grain        = "Monthly"

  time_period {
    start_date = var.budget_start_date
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    contact_roles  = ["Owner"]
    contact_emails = var.budget_contact_emails
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_roles  = ["Owner"]
    contact_emails = var.budget_contact_emails
  }
}
