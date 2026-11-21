# Azure Secure Storage Account Module (`modules/storage`)

## Overview
This module provisions an enterprise-hardened Azure Storage Account and private Blob Containers adhering to CIS Microsoft Azure Foundations Benchmark and Checkov compliance policies.

## Security Controls Enforced (Hard-Coded Safe Settings)
1. **TLS 1.2+ Enforced:** `min_tls_version = "TLS1_2"` (CKV_AZURE_44)
2. **HTTPS-Only Traffic:** `https_traffic_only_enabled = true` (CKV_AZURE_59)
3. **Disabled Public Blob Access:** `allow_nested_items_to_be_public = false` (CKV_AZURE_190)
4. **Default Network Deny:** `network_rules { default_action = "Deny" }` with bypass for authorized Azure services (CKV_AZURE_35, CKV_AZURE_111)
5. **Infrastructure Encryption:** `infrastructure_encryption_enabled = true` enables double encryption at rest.
6. **Key Access Governance:** `shared_access_key_enabled = false` enforces modern Entra ID (Azure AD) role-based identity authentication over shared account keys (CKV_AZURE_206).
7. **Data Protection & Immutability:**
   - Blob versioning enabled (`versioning_enabled = true`, CKV_AZURE_246).
   - Blob soft delete retention enabled (default 14 days, CKV_AZURE_244).
   - Container soft delete retention enabled (default 14 days, CKV_AZURE_245).
8. **Private Containers:** All containers are explicitly configured with `container_access_type = "private"`.

## Usage Example
```hcl
module "secure_storage" {
  source = "../../modules/storage"

  storage_account_name = "stguardrailsdev01"
  resource_group_name  = "rg-guardrails-dev"
  location             = "eastus"
  environment          = "dev"
  account_tier         = "Standard"
  account_replication_type = "GRS"
  containers           = ["appdata", "backups"]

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
| `storage_account_name` | Storage account name | `string` | n/a | yes | 3-24 lowercase alphanumeric |
| `resource_group_name` | Azure Resource Group name | `string` | n/a | yes | Non-empty |
| `location` | Target Azure region | `string` | n/a | yes | Non-empty |
| `account_tier` | Storage tier | `string` | `"Standard"` | no | `Standard` or `Premium` |
| `account_replication_type` | Data replication strategy | `string` | `"GRS"` | no | LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS |
| `environment` | Environment identifier | `string` | `"dev"` | no | dev, test, staging, prod |
| `containers` | List of container names | `list(string)` | `["data"]` | no | Valid Azure container names |
| `allowed_ip_ranges` | Allowed public CIDRs | `list(string)` | `[]` | no | IPv4 CIDR list |
| `allowed_subnet_ids` | Permitted VNet Subnet IDs | `list(string)` | `[]` | no | Valid resource IDs |
| `blob_soft_delete_retention_days` | Soft delete days | `number` | `14` | no | 7 to 365 |
| `container_soft_delete_retention_days` | Soft delete days | `number` | `14` | no | 7 to 365 |
| `tags` | Mandatory resource tags | `map(string)` | standard map | no | Must contain `Environment` & `Project` |

## Outputs
| Name | Description |
|------|-------------|
| `id` | Resource ID of the storage account |
| `name` | Storage account name |
| `primary_blob_endpoint` | Primary blob endpoint URL |
| `containers` | Map of container names to container IDs |
