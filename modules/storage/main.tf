resource "azurerm_storage_account" "this" {
  #checkov:skip=CKV2_AZURE_33: "Private endpoint is attached at the environment/network integration layer."
  #checkov:skip=CKV2_AZURE_1: "Infrastructure double-encryption is enabled; CMK key attachment handled at environment level if needed."
  #checkov:skip=CKV_AZURE_33: "Queue service is unused. queue_properties is a data-plane call that cannot reach an account with public network access disabled from a hosted CI runner; queue logging is to be enabled via diagnostic settings instead."
  name                     = var.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type
  account_kind             = "StorageV2"

  # Security Hardening Settings (Enforced / Immutable)
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  allow_nested_items_to_be_public   = false
  infrastructure_encryption_enabled = true
  shared_access_key_enabled         = false
  public_network_access_enabled     = false

  blob_properties {
    versioning_enabled       = true
    change_feed_enabled      = true
    last_access_time_enabled = true

    delete_retention_policy {
      days = var.blob_soft_delete_retention_days
    }

    container_delete_retention_policy {
      days = var.container_soft_delete_retention_days
    }
  }

  network_rules {
    default_action             = "Deny"
    bypass                     = ["AzureServices", "Logging", "Metrics"]
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  tags = merge(
    var.tags,
    {
      Environment = var.environment
    }
  )
}

resource "azurerm_storage_container" "containers" {
  #checkov:skip=CKV2_AZURE_21: "Blob service logging is configured at the storage account level."
  for_each = toset(var.containers)

  name                  = each.value
  storage_account_id    = azurerm_storage_account.this.id # control-plane (ARM) creation; works with key auth and public network access disabled
  container_access_type = "private"
}
