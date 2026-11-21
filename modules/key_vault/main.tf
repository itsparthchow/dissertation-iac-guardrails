resource "azurerm_key_vault" "this" {
  #checkov:skip=CKV2_AZURE_32: "Private endpoint is attached at the environment/network integration layer."
  name                = var.key_vault_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = var.tenant_id
  sku_name            = var.sku_name

  # Security Hardening Settings (Enforced / Immutable)
  purge_protection_enabled      = true
  soft_delete_retention_days    = var.soft_delete_retention_days
  rbac_authorization_enabled    = true
  enabled_for_disk_encryption   = true
  public_network_access_enabled = false

  network_acls {
    default_action             = "Deny"
    bypass                     = "AzureServices"
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  tags = var.tags
}
