# Azure Secure Network Security Group (NSG) Module (`modules/nsg`)

## Overview
This module provisions a hardened Azure Network Security Group (NSG) enforcing Zero Trust network boundaries. It implements variable-level syntactic guardrails and Checkov compliance policies (CKV_AZURE_9, CKV_AZURE_10, CKV_AZURE_160).

## Security Controls Enforced (Hard-Coded Safe Settings)
1. **Management Port Lockdown (Syntactic Guardrail):**
   - Built-in Terraform `validation {}` blocks inspect every inbound rule.
   - Any rule attempting to allow port 22 (SSH), port 3389 (RDP), or wildcard `*` from `0.0.0.0/0`, `*`, or `Internet` is aborted during `terraform validate` and `terraform plan`.
2. **Explicit Deny-All Inbound Rule (Priority 4096):**
   - Provisions an explicit `DenyAllInboundExplicit` rule at priority 4096.
   - Prevents reliance on Azure platform default rules and establishes verifiable defense-in-depth.
3. **Mandatory Documentation:**
   - Enforces non-empty rule `description` fields on all configured security rules.

## Usage Example
```hcl
module "secure_nsg" {
  source = "../../modules/nsg"

  nsg_name            = "nsg-app-dev-01"
  resource_group_name = "rg-guardrails-dev"
  location            = "eastus"

  custom_rules = [
    {
      name                       = "AllowHttpsFromCorporateVNet"
      priority                   = 200
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "10.0.0.0/16"
      destination_address_prefix = "*"
      description                = "Allow HTTPS ingress strictly from internal corporate virtual network."
    }
  ]

  tags = {
    Environment = "dev"
    Project     = "IaC Guardrails"
    ManagedBy   = "Terraform"
    Owner       = "Parth"
  }
}
```

## Inputs
| Name | Description | Type | Default | Required | Validation |
|------|-------------|------|---------|:--------:|------------|
| `nsg_name` | Name of the NSG | `string` | n/a | yes | 1-80 alphanumeric, `_`, `.`, `-` |
| `resource_group_name` | Azure Resource Group name | `string` | n/a | yes | Non-empty |
| `location` | Target Azure region | `string` | n/a | yes | Non-empty |
| `custom_rules` | List of rule objects | `list(object)` | `[]` | no | Validated priority, direction, and no open SSH/RDP |
| `enable_default_deny_inbound` | Deploy explicit DenyAll rule | `bool` | `true` | no | Boolean |
| `tags` | Mandatory resource tags | `map(string)` | standard map | no | Must contain `Environment` & `Project` |

## Outputs
| Name | Description |
|------|-------------|
| `id` | Resource ID of the Network Security Group |
| `name` | NSG name |
| `rules` | Map of rule names to rule resource IDs |
