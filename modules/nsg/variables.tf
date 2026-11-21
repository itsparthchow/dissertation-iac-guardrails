variable "nsg_name" {
  description = "The name of the Network Security Group (1-80 characters, alphanumeric, underscores, periods, hyphens)."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.-]{1,80}$", var.nsg_name))
    error_message = "The nsg_name must be 1-80 characters and contain only letters, numbers, underscores, periods, and hyphens."
  }
}

variable "resource_group_name" {
  description = "The name of the resource group in which the NSG is created."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "The resource_group_name must not be empty."
  }
}

variable "location" {
  description = "The Azure region where the NSG should exist."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "The location must not be empty."
  }
}

variable "custom_rules" {
  description = "List of custom security rules to apply to the NSG."
  type = list(object({
    name                       = string
    priority                   = number
    direction                  = string
    access                     = string
    protocol                   = string
    source_port_range          = string
    destination_port_range     = string
    source_address_prefix      = string
    destination_address_prefix = string
    description                = string
  }))
  default = []

  validation {
    condition = alltrue([
      for r in var.custom_rules :
      r.priority >= 100 && r.priority <= 4095 &&
      contains(["Inbound", "Outbound"], r.direction) &&
      contains(["Allow", "Deny"], r.access) &&
      contains(["Tcp", "Udp", "Icmp", "*"], r.protocol) &&
      length(trimspace(r.description)) > 0
    ])
    error_message = "Every rule must have a valid priority (100-4095), direction (Inbound/Outbound), access (Allow/Deny), protocol (Tcp/Udp/Icmp/*), and a descriptive non-empty description."
  }

  validation {
    condition = alltrue([
      for r in var.custom_rules : !(
        r.direction == "Inbound" &&
        r.access == "Allow" &&
        (r.source_address_prefix == "*" || r.source_address_prefix == "0.0.0.0/0" || lower(r.source_address_prefix) == "internet") &&
        (
          r.destination_port_range == "*" ||
          r.destination_port_range == "22" ||
          r.destination_port_range == "3389" ||
          can(regex("(^|,)(22|3389)($|,)", r.destination_port_range))
        )
      )
    ])
    error_message = "Security Violation: Inbound Allow rules for SSH (port 22), RDP (port 3389), or wildcard port ranges from open sources (0.0.0.0/0, *, Internet) are strictly forbidden."
  }
}

variable "enable_default_deny_inbound" {
  description = "Whether to create an explicit DenyAllInbound rule at priority 4096 for defense-in-depth."
  type        = bool
  default     = true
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
