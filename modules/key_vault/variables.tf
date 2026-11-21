variable "key_vault_name" {
  description = "The name of the Key Vault (3-24 characters, alphanumeric and hyphens, begins with letter, ends with alphanumeric)."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$", var.key_vault_name))
    error_message = "Key Vault name must be between 3 and 24 characters, begin with a letter, end with a letter or digit, and contain only alphanumeric characters and hyphens."
  }
}

variable "resource_group_name" {
  description = "The name of the resource group in which the Key Vault is created."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "The resource_group_name must not be empty."
  }
}

variable "location" {
  description = "The Azure region where the Key Vault should exist."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "The location must not be empty."
  }
}

variable "tenant_id" {
  description = "The Azure Active Directory / Entra ID tenant ID used for authenticating requests to the key vault."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "The tenant_id must be a valid 36-character UUID/GUID."
  }
}

variable "sku_name" {
  description = "The Name of the SKU used for this Key Vault ('standard' or 'premium')."
  type        = string
  default     = "standard"

  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "The sku_name must be either 'standard' or 'premium'."
  }
}

variable "soft_delete_retention_days" {
  description = "The number of days that items should be retained for once soft-deleted (7-90 days)."
  type        = number
  default     = 90

  validation {
    condition     = var.soft_delete_retention_days >= 7 && var.soft_delete_retention_days <= 90
    error_message = "The soft_delete_retention_days must be between 7 and 90 days."
  }
}

variable "allowed_ip_ranges" {
  description = "List of public IP or IP ranges in CIDR format allowed to access this Key Vault."
  type        = list(string)
  default     = []
}

variable "allowed_subnet_ids" {
  description = "List of virtual network subnet IDs permitted to access this Key Vault."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "A mapping of tags to assign to the resource. Must include 'Environment' and 'Project'."
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "IaC Guardrails"
    ManagedBy   = "Terraform"
  }

  validation {
    condition     = contains(keys(var.tags), "Environment") && contains(keys(var.tags), "Project")
    error_message = "The tags map must contain at least 'Environment' and 'Project' keys."
  }
}
