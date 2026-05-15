variable "subscription_id" {
  description = "Azure subscription ID. Leave null to use the active az CLI subscription."
  type        = string
  default     = null
}

variable "location" {
  description = "Azure region for the demo."
  type        = string
  default     = "eastus2"
}

variable "resource_group_name" {
  description = "Resource group for all demo resources."
  type        = string
  default     = "rg-aegis-foundry-demo-eus2"
}

variable "fortiaigate_base_url" {
  description = "OpenAI-compatible base URL exposed by GKE FortiAIGate, for example https://<host>/v1/azure-foundry."
  type        = string

  validation {
    condition     = startswith(var.fortiaigate_base_url, "https://")
    error_message = "Use an HTTPS FortiAIGate base URL."
  }
}

variable "fortiaigate_api_key" {
  description = "FortiAIGate API key used by the Azure-hosted agent."
  type        = string
  sensitive   = true
}

variable "container_image" {
  description = "Initial container image. The build script updates the Container App to the ACR-hosted app image."
  type        = string
  default     = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
}

variable "foundry_project_name" {
  description = "Azure AI Foundry project name."
  type        = string
  default     = "aegis-foundry-agent"
}

variable "foundry_deployment_name" {
  description = "Deployment name used by FortiAIGate and the app model field."
  type        = string
  default     = "aegis-gpt5-mini"
}

variable "foundry_model_name" {
  description = "Azure AI Foundry model name. If quota blocks this model, explicitly change to the documented fallback."
  type        = string
  default     = "gpt-5-mini"
}

variable "foundry_model_version" {
  description = "Azure AI Foundry model version."
  type        = string
  default     = "2025-08-07"
}

variable "foundry_deployment_sku" {
  description = "Deployment SKU for the Foundry model."
  type        = string
  default     = "GlobalStandard"
}

variable "foundry_deployment_capacity" {
  description = "Small demo capacity for the Foundry model deployment."
  type        = number
  default     = 1
}

variable "monthly_budget_amount" {
  description = "Resource-group monthly budget amount in USD."
  type        = number
  default     = 100
}

variable "budget_start_date" {
  description = "Budget start date. Must be first day of a month in RFC3339 format."
  type        = string
  default     = "2026-05-01T00:00:00Z"
}

variable "budget_contact_emails" {
  description = "Optional emails for budget alerts."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags merged into the default cost-allocation tags."
  type        = map(string)
  default     = {}
}
