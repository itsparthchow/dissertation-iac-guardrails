output "id" {
  description = "The ID of the Network Security Group."
  value       = azurerm_network_security_group.this.id
}

output "name" {
  description = "The name of the Network Security Group."
  value       = azurerm_network_security_group.this.name
}

output "rules" {
  description = "Map of all created custom security rules."
  value       = { for name, rule in azurerm_network_security_rule.custom : name => rule.id }
}
