# Azure Secure Key Vault Module (`modules/key_vault`)

## Overview
This module provisions a security-hardened Azure Key Vault adhering to CIS Azure Benchmark and Checkov compliance policies (CKV_AZURE_42, CKV_AZURE_109, CKV_AZURE_110, CKV_AZURE_186, CKV_AZURE_189).

## Security Controls Enforced (Hard-Coded Safe Settings)
1. **Purge Protection Enforced:** `purge_protection_enabled = true` prevents immediate or permanent deletion of secrets by malicious actors or compromised identities (CKV_AZURE_109).
2. **Soft Delete Retention:** Configured to `soft_delete_retention_days = 90` (maximum window, CKV_AZURE_42).
3. **Azure RBAC Authorization:** `enable_rbac_authorization = true` replaces legacy, coarse-grained access policies with granular Azure Active Directory / Entra ID role assignments (CKV_AZURE_186).
4. **Firewall and Network Isolation:** `network_acls` block configured with `default_action = "Deny"` and `bypass = "AzureServices"` (CKV_AZURE_110, CKV_AZURE_189).
5. **Disk Encryption Permitted:** `enabled_for_disk_encryption = true` enables secure volume encryption for Virtual Machines (CKV_AZURE_107).

## Usage Example
```hcl
module "secure_key_vault" {
  source = "../../modules/key_vault"

  key_vault_name      = "kv-guardrails-dev-01"
  resource_group_name = "rg-guardrails-dev"
  location            = "eastus"
  tenant_id           = "11111111-2222-3333-4444-555555555555"
  sku_name            = "standard"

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
| `key_vault_name` | Key Vault name | `string` | n/a | yes | 3-24 chars, starts with letter, ends with letter/number, hyphens allowed |
| `resource_group_name` | Azure Resource Group name | `string` | n/a | yes | Non-empty |
| `location` | Target Azure region | `string` | n/a | yes | Non-empty |
| `tenant_id` | Entra ID / Azure AD Tenant ID | `string` | n/a | yes | Valid UUID/GUID |
| `sku_name` | Vault SKU | `string` | `"standard"` | no | `standard` or `premium` |
| `soft_delete_retention_days` | Retention days | `number` | `90` | no | 7 to 90 |
| `allowed_ip_ranges` | Allowed public CIDRs | `list(string)` | `[]` | no | IPv4 CIDR list |
| `allowed_subnet_ids` | Permitted VNet Subnet IDs | `list(string)` | `[]` | no | Valid resource IDs |
| `tags` | Mandatory resource tags | `map(string)` | standard map | no | Must contain `Environment` & `Project` |

## Outputs
| Name | Description |
|------|-------------|
| `id` | Resource ID of the Key Vault |
| `name` | Key Vault name |
| `vault_uri` | Vault URI for secret retrieval |
