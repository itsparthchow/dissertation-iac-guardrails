variable "storage_account_name" {
  description = "Name of the storage account (3-24 characters, lowercase alphanumeric)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "The storage_account_name must be between 3 and 24 characters and contain only lowercase letters and numbers."
  }
}

variable "resource_group_name" {
  description = "The name of the resource group in which the storage account is created."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "The resource_group_name must not be empty."
  }
}

variable "location" {
  description = "The Azure region where the storage account should exist."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "The location must not be empty."
  }
}

variable "account_tier" {
  description = "Defines the Tier to use for this storage account (Standard or Premium)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "The account_tier must be either 'Standard' or 'Premium'."
  }
}

variable "account_replication_type" {
  description = "Defines the type of replication to use for this storage account (LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS)."
  type        = string
  default     = "GRS"

  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "The account_replication_type must be a valid redundancy option: LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS."
  }
}

variable "environment" {
  description = "Deployment environment identifier (dev, test, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "staging", "prod"], var.environment)
    error_message = "The environment must be one of: dev, test, staging, prod."
  }
}

variable "containers" {
  description = "List of blob container names to create within this storage account."
  type        = list(string)
  default     = ["data"]

  validation {
    condition     = alltrue([for c in var.containers : can(regex("^[a-z0-9]([a-z0-9-]{1,61}[a-z0-9])?$", c))])
    error_message = "Each container name must be valid: 3-63 lowercase alphanumeric characters or hyphens."
  }
}

variable "allowed_ip_ranges" {
  description = "List of public IP or IP ranges in CIDR format allowed to access this storage account."
  type        = list(string)
  default     = []
}

variable "allowed_subnet_ids" {
  description = "List of virtual network subnet IDs permitted to access this storage account."
  type        = list(string)
  default     = []
}

variable "blob_soft_delete_retention_days" {
  description = "Number of days that deleted blobs should be retained (7-365)."
  type        = number
  default     = 14

  validation {
    condition     = var.blob_soft_delete_retention_days >= 7 && var.blob_soft_delete_retention_days <= 365
    error_message = "Blob soft delete retention days must be between 7 and 365."
  }
}

variable "container_soft_delete_retention_days" {
  description = "Number of days that deleted containers should be retained (7-365)."
  type        = number
  default     = 14

  validation {
    condition     = var.container_soft_delete_retention_days >= 7 && var.container_soft_delete_retention_days <= 365
    error_message = "Container soft delete retention days must be between 7 and 365."
  }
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
