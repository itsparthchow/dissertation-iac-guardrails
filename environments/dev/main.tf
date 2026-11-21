resource "azurerm_resource_group" "dev" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

module "secure_storage" {
  source = "../../modules/storage"

  storage_account_name     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.dev.name
  location                 = azurerm_resource_group.dev.location
  environment              = var.environment
  account_tier             = "Standard"
  account_replication_type = "LRS"
  containers               = ["devdata", "backups"]
  tags                     = var.tags
}

module "secure_nsg" {
  source = "../../modules/nsg"

  nsg_name            = "nsg-guardrails-dev-01"
  resource_group_name = azurerm_resource_group.dev.name
  location            = azurerm_resource_group.dev.location

  custom_rules = [
    {
      name                       = "AllowInternalHttpsInbound"
      priority                   = 200
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "10.0.0.0/16"
      destination_address_prefix = "*"
      description                = "Allow HTTPS ingress strictly from the internal 10.0.0.0/16 subnet."
    }
  ]

  enable_default_deny_inbound = true
  tags                        = var.tags
}

module "secure_key_vault" {
  source = "../../modules/key_vault"

  key_vault_name             = var.key_vault_name
  resource_group_name        = azurerm_resource_group.dev.name
  location                   = azurerm_resource_group.dev.location
  tenant_id                  = var.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 90
  tags                       = var.tags
}
