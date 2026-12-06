output "resource_group_name" {
  description = "The name of the provisioned dev resource group."
  value       = data.azurerm_resource_group.dev.name
}

output "storage_account_id" {
  description = "The ID of the provisioned secure storage account."
  value       = module.secure_storage.id
}

output "storage_account_name" {
  description = "The name of the provisioned secure storage account."
  value       = module.secure_storage.name
}

output "nsg_id" {
  description = "The ID of the provisioned network security group."
  value       = module.secure_nsg.id
}

output "nsg_name" {
  description = "The name of the provisioned network security group."
  value       = module.secure_nsg.name
}

output "key_vault_id" {
  description = "The ID of the provisioned secure Key Vault."
  value       = module.secure_key_vault.id
}

output "key_vault_uri" {
  description = "The URI of the provisioned secure Key Vault."
  value       = module.secure_key_vault.vault_uri
}
