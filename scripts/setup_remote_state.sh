#!/usr/bin/env bash
set -euo pipefail

# Bootstrap script for Azure Remote State Storage Account with Security Best Practices
LOCATION="${1:-eastus}"
RESOURCE_GROUP_NAME="${2:-rg-tfstate-mgmt}"
STORAGE_PREFIX="${3:-sttfstate}"

echo "==> Verifying Azure CLI authentication..."
az account show -o table

RANDOM_SUFFIX=$((100000 + RANDOM % 900000))
STORAGE_ACCOUNT_NAME="${STORAGE_PREFIX}${RANDOM_SUFFIX}"

echo "==> Creating Resource Group: ${RESOURCE_GROUP_NAME} in ${LOCATION}..."
az group create \
    --name "${RESOURCE_GROUP_NAME}" \
    --location "${LOCATION}" \
    --tags Environment=mgmt Project="IaC Guardrails" ManagedBy=Terraform \
    --output table

echo "==> Creating Hardened Storage Account: ${STORAGE_ACCOUNT_NAME}..."
az storage account create \
    --name "${STORAGE_ACCOUNT_NAME}" \
    --resource-group "${RESOURCE_GROUP_NAME}" \
    --location "${LOCATION}" \
    --sku Standard_LRS \
    --kind StorageV2 \
    --min-tls-version TLS1_2 \
    --https-only true \
    --allow-blob-public-access false \
    --allow-shared-key-access true \
    --tags Environment=mgmt Project="IaC Guardrails" ManagedBy=Terraform \
    --output table

echo "==> Enabling Blob Versioning and Soft Delete..."
az storage account blob-service-properties update \
    --account-name "${STORAGE_ACCOUNT_NAME}" \
    --resource-group "${RESOURCE_GROUP_NAME}" \
    --enable-versioning true \
    --enable-delete-retention true \
    --delete-retention-days 14 \
    --enable-container-delete-retention true \
    --container-delete-retention-days 14 \
    --output table

echo "==> Creating 'tfstate' container..."
az storage container create \
    --name "tfstate" \
    --account-name "${STORAGE_ACCOUNT_NAME}" \
    --auth-mode login \
    --output table

echo ""
echo "=========================================================="
echo " Remote State Storage Created Successfully!"
echo "=========================================================="
echo "Resource Group:       ${RESOURCE_GROUP_NAME}"
echo "Storage Account Name: ${STORAGE_ACCOUNT_NAME}"
echo "Container Name:       tfstate"
echo "State Key (dev):      dev.terraform.tfstate"
echo "=========================================================="
