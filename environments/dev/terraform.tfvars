# Development Environment Variable Values
environment          = "dev"
location             = "eastus"
resource_group_name  = "rg-guardrails-dev"
storage_account_name = "stguardrailsdev02"
key_vault_name       = "kv-guardrails-dev-01"

# Replace with your actual Azure Active Directory / Entra ID Tenant ID
# Run: az account show --query tenantId -o tsv
tenant_id = "f57a540e-0286-40da-92f9-0a96c6c276c8"

tags = {
  Environment = "dev"
  Project     = "IaC Guardrails"
  ManagedBy   = "Terraform"
  Owner       = "Parth"
}
