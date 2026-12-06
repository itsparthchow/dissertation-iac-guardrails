<#
.SYNOPSIS
    Sets up passwordless OIDC authentication between GitHub Actions and Microsoft Azure.
.DESCRIPTION
    Creates:
    1. Target Resource Group (if it does not exist)
    2. Entra ID App Registration and Service Principal
    3. Federated Identity Credentials for GitHub branch, pull requests, and 'dev' environment
    4. Least-privilege RBAC role assignments scoped strictly to the target resource group
       (and remote state resource group if present)
.EXAMPLE
    .\scripts\setup_oidc.ps1 -GitHubRepo "parthchaudhary/dissertation-iac-guardrails"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")]
    [string]$GitHubRepo,

    [string]$Branch = "master",
    [string]$EnvironmentName = "dev",
    [string]$ResourceGroupName = "rg-guardrails-dev",
    [string]$StateResourceGroupName = "rg-tfstate-mgmt",
    [string]$Location = "eastus",
    [string]$AppDisplayName = "sp-iac-guardrails-github"
)

$ErrorActionPreference = "Stop"

Write-Host "==> Verifying Azure CLI session..." -ForegroundColor Cyan
$account = az account show --output json | ConvertFrom-Json
$subscriptionId = $account.id
$tenantId = $account.tenantId
Write-Host "Subscription: $($account.name) ($subscriptionId)"
Write-Host "Tenant ID:    $tenantId"

# 1. Ensure target Resource Group exists for least-privilege scoping
Write-Host "==> Ensuring Resource Group '$ResourceGroupName' exists..." -ForegroundColor Cyan
az group create `
    --name $ResourceGroupName `
    --location $Location `
    --tags Environment=$EnvironmentName Project="IaC Guardrails" ManagedBy=Terraform Owner=Parth `
    --output none

# 2. Create or reuse Entra ID App Registration
Write-Host "==> Creating/Fetching Entra ID App Registration '$AppDisplayName'..." -ForegroundColor Cyan
$existingApps = az ad app list --display-name $AppDisplayName --output json | ConvertFrom-Json
if ($existingApps.Count -gt 0) {
    $app = $existingApps[0]
    Write-Host "Reusing existing App Registration: $($app.appId)" -ForegroundColor Yellow
} else {
    $app = az ad app create --display-name $AppDisplayName --output json | ConvertFrom-Json
    Write-Host "Created App Registration: $($app.appId)" -ForegroundColor Green
}

$appId = $app.appId
$appObjectId = $app.id

# 3. Create or reuse Service Principal
Write-Host "==> Ensuring Service Principal exists..." -ForegroundColor Cyan
$existingSp = az ad sp list --filter "appId eq '$appId'" --output json | ConvertFrom-Json
if ($existingSp.Count -gt 0) {
    $spObjectId = $existingSp[0].id
} else {
    $sp = az ad sp create --id $appId --output json | ConvertFrom-Json
    $spObjectId = $sp.id
    Start-Sleep -Seconds 5
}

# 4. Create Federated Identity Credentials for GitHub Actions OIDC
$issuer = "https://token.actions.githubusercontent.com"
$audience = "api://AzureADTokenExchange"

$credentials = @(
    @{
        name        = "github-branch-$Branch"
        subject     = "repo:${GitHubRepo}:ref:refs/heads/${Branch}"
        description = "GitHub Actions OIDC for $Branch branch"
    },
    @{
        name        = "github-pull-request"
        subject     = "repo:${GitHubRepo}:pull_request"
        description = "GitHub Actions OIDC for Pull Requests"
    },
    @{
        name        = "github-env-$EnvironmentName"
        subject     = "repo:${GitHubRepo}:environment:${EnvironmentName}"
        description = "GitHub Actions OIDC for $EnvironmentName environment"
    }
)

$existingCreds = az ad app federated-credential list --id $appObjectId --output json | ConvertFrom-Json
$existingCredNames = $existingCreds | ForEach-Object { $_.name }

foreach ($cred in $credentials) {
    if ($existingCredNames -contains $cred.name) {
        Write-Host "Federated credential '$($cred.name)' already exists. Skipping." -ForegroundColor Yellow
        continue
    }

    $payload = @{
        name        = $cred.name
        issuer      = $issuer
        subject     = $cred.subject
        description = $cred.description
        audiences   = @($audience)
    } | ConvertTo-Json -Compress

    $tmpFile = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($tmpFile, $payload, [System.Text.UTF8Encoding]::new($false))
    az ad app federated-credential create --id $appObjectId --parameters "@$tmpFile" --output none
    Remove-Item $tmpFile -Force
    Write-Host "Created federated credential: $($cred.name) ($($cred.subject))" -ForegroundColor Green
}

# 5. Least-Privilege RBAC Role Assignments (Resource-Group scoped, never subscription-wide)
Write-Host "==> Assigning least-privilege 'Contributor' role on Resource Group '$ResourceGroupName'..." -ForegroundColor Cyan
$rgScope = "/subscriptions/$subscriptionId/resourceGroups/$ResourceGroupName"
az role assignment create `
    --assignee-object-id $spObjectId `
    --assignee-principal-type ServicePrincipal `
    --role "Contributor" `
    --scope $rgScope `
    --output none

# Grant state storage access if the remote state resource group exists
$stateRgExists = az group exists --name $StateResourceGroupName
if ($stateRgExists -eq "true") {
    Write-Host "==> Assigning 'Storage Blob Data Contributor' on '$StateResourceGroupName' for Terraform state..." -ForegroundColor Cyan
    $stateScope = "/subscriptions/$subscriptionId/resourceGroups/$StateResourceGroupName"
    az role assignment create `
        --assignee-object-id $spObjectId `
        --assignee-principal-type ServicePrincipal `
        --role "Storage Blob Data Contributor" `
        --scope $stateScope `
        --output none
}

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Green
Write-Host " OIDC Setup Complete! Add these 3 Secrets to GitHub Actions:" -ForegroundColor Green
Write-Host " (Repo -> Settings -> Secrets and variables -> Actions)" -ForegroundColor Green
Write-Host "=================================================================" -ForegroundColor Green
Write-Host "AZURE_CLIENT_ID       = $appId"
Write-Host "AZURE_TENANT_ID       = $tenantId"
Write-Host "AZURE_SUBSCRIPTION_ID = $subscriptionId"
Write-Host "=================================================================" -ForegroundColor Green
