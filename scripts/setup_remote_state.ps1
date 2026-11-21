<#
.SYNOPSIS
    Bootstrap script for Azure Remote State Storage Account with Security Best Practices.
.DESCRIPTION
    Creates:
    1. Resource Group: rg-tfstate-mgmt
    2. Storage Account: Hardened with TLS 1.2, HTTPS-only, no public blob access, versioning, soft-delete.
    3. Storage Container: tfstate
    4. Outputs backend configuration snippet for Terraform.
#>

[CmdletBinding()]
param(
    [string]$Location = "eastus",
    [string]$ResourceGroupName = "rg-tfstate-mgmt",
    [string]$StorageAccountPrefix = "sttfstate"
)

$ErrorActionPreference = "Stop"

Write-Host "==> Verifying Azure CLI authentication..."
$account = az account show --output json | ConvertFrom-Json
if (-not $account) {
    Write-Error "Not logged into Azure CLI. Run 'az login' first."
}
$subscriptionId = $account.id
Write-Host "Using Subscription: $($account.name) ($subscriptionId)"

# 1. Create Resource Group
Write-Host "==> Creating Resource Group: $ResourceGroupName in $Location..."
az group create `
    --name $ResourceGroupName `
    --location $Location `
    --tags Environment=mgmt Project="IaC Guardrails" ManagedBy=Terraform `
    --output table

# 2. Generate unique storage account name (3-24 chars, lowercase alphanumeric)
$uniqueSuffix = (Get-Random -Minimum 100000 -Maximum 999999)
$storageAccountName = "$($StorageAccountPrefix)$uniqueSuffix".ToLower()
Write-Host "==> Creating Hardened Storage Account: $storageAccountName..."

az storage account create `
    --name $storageAccountName `
    --resource-group $ResourceGroupName `
    --location $Location `
    --sku Standard_LRS `
    --kind StorageV2 `
    --min-tls-version TLS1_2 `
    --https-only true `
    --allow-blob-public-access false `
    --allow-shared-key-access true `
    --tags Environment=mgmt Project="IaC Guardrails" ManagedBy=Terraform `
    --output table

# 3. Configure Blob Service Properties (Versioning & Soft Delete)
Write-Host "==> Enabling Blob Versioning and Soft Delete..."
az storage account blob-service-properties update `
    --account-name $storageAccountName `
    --resource-group $ResourceGroupName `
    --enable-versioning true `
    --enable-delete-retention true `
    --delete-retention-days 14 `
    --enable-container-delete-retention true `
    --container-delete-retention-days 14 `
    --output table

# 4. Create Container for Terraform State
Write-Host "==> Creating 'tfstate' container..."
az storage container create `
    --name "tfstate" `
    --account-name $storageAccountName `
    --auth-mode login `
    --output table

Write-Host ""
Write-Host "=========================================================="
Write-Host " Remote State Storage Created Successfully!"
Write-Host "=========================================================="
Write-Host "Resource Group:       $ResourceGroupName"
Write-Host "Storage Account Name: $storageAccountName"
Write-Host "Container Name:       tfstate"
Write-Host "State Key (dev):      dev.terraform.tfstate"
Write-Host ""
Write-Host "Use this in environments/dev/versions.tf backend block:"
Write-Host @"
terraform {
  backend "azurerm" {
    resource_group_name  = "$ResourceGroupName"
    storage_account_name = "$storageAccountName"
    container_name       = "tfstate"
    key                  = "dev.terraform.tfstate"
  }
}
"@
Write-Host "=========================================================="
