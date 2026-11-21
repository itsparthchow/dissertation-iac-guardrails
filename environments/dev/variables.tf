variable "environment" {
  description = "Target deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, test, staging, prod."
  }
}

variable "location" {
  description = "Primary Azure region for dev resources."
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Name of the resource group for development resources."
  type        = string
  default     = "rg-guardrails-dev"
}

variable "storage_account_name" {
  description = "Name of the development storage account."
  type        = string
  default     = "stguardrailsdev01"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "The storage_account_name must be between 3 and 24 lowercase alphanumeric characters."
  }
}

variable "key_vault_name" {
  description = "Name of the development Key Vault."
  type        = string
  default     = "kv-guardrails-dev-01"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$", var.key_vault_name))
    error_message = "Key Vault name must be between 3 and 24 characters, begin with a letter, end with a letter/digit, and contain only alphanumeric and hyphens."
  }
}

variable "tenant_id" {
  description = "Azure Active Directory / Entra ID tenant ID."
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "The tenant_id must be a valid GUID/UUID."
  }
}

variable "tags" {
  description = "Standard resource tags for governance and cost tracking."
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "IaC Guardrails"
    ManagedBy   = "Terraform"
    Owner       = "Parth"
  }

  validation {
    condition     = contains(keys(var.tags), "Environment") && contains(keys(var.tags), "Project")
    error_message = "Tags must contain at least 'Environment' and 'Project' keys."
  }
}
