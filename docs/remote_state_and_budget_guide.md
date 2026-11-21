# Phase 1 Guide: Azure Account, Budget Alerts & Remote State

This guide documents the procedures for Phase 1 of the dissertation project: setting up Azure credentials, configuring cost alerts, and deploying the protected remote state storage.

---

## 1. Azure Account, Subscription & Credits

### Verification via Azure CLI
```bash
# 1. Sign in to Azure
az login

# 2. View current subscription and tenant
az account show --output table

# 3. List all available subscriptions
az account list --output table

# 4. Set default subscription (if multiple exist)
az account set --subscription "<YOUR_SUBSCRIPTION_ID_OR_NAME>"
```

### Checking Credits & Spending (Azure Portal)
1. Navigate to the **[Azure Portal](https://portal.azure.com/)**.
2. In the top search bar, search for **Cost Management + Billing**.
3. Select your Subscription (e.g., Azure for Students, Free Trial, or Pay-As-You-Go).
4. Review your remaining credits, current billing cycle, and burn rate.
5. **Screenshot Opportunity (SS-01/SS-02):** Capture the subscription overview showing active credits and subscription ID (masking sensitive tenant IDs if required).

---

## 2. Setting Up an Azure Budget Alert

Setting a budget alert prevents unintended spend during pipeline runs and evaluation phases (Phases 3 & 4).

### Option A: Via Azure Portal (Recommended for Screenshots)
1. In **Cost Management + Billing** -> **Cost Management**, select **Budgets**.
2. Click **+ Add**.
3. Configure Budget Details:
   - **Name:** `dissertation-project-budget`
   - **Reset Period:** Monthly
   - **Creation Date:** Start of current month
   - **Expiration Date:** End of project (e.g., Feb 2027)
   - **Budget Amount:** e.g., `£15` / `$20` / `₹1500` (depending on currency / credit limit).
4. Set Alert Conditions:
   - Alert 1: `50%` of budget (Actual) -> Send Email notification.
   - Alert 2: `80%` of budget (Actual) -> Send Email notification.
   - Alert 3: `100%` of budget (Forecasted / Actual) -> Urgent Email notification.
5. Provide your notification email address.
6. Click **Create**.
7. **Screenshot Opportunity (SS-02):** Take a screenshot of the configured budget alert and threshold cards for your dissertation report log.

### Option B: Via Azure CLI
```bash
az consumption budget create \
    --budget-name "dissertation-budget" \
    --amount 20 \
    --time-grain monthly \
    --start-date "$(date +%Y-%m-01)" \
    --end-date "2027-02-28" \
    --category cost
```

---

## 3. Protected Remote State Storage

Terraform state stores metadata about managed cloud infrastructure and may contain sensitive identifiers. Storing state locally risks corruption, team concurrency collisions, or accidental deletion.

### Security Guardrails Implemented in State Storage:
1. **Encryption at Rest:** Storage account encrypted using 256-bit AES encryption with infrastructure double-encryption.
2. **TLS 1.2+ Enforced:** Minimum TLS version set to `TLS1_2`.
3. **HTTPS-Only Traffic:** Prevents plain HTTP traffic in transit.
4. **Blob Versioning Enabled:** Retains past versions of `.tfstate` to recover from corrupt state applies.
5. **Soft Delete (14 Days):** Protects state blobs and containers from accidental deletion.
6. **Public Blob Access Disabled:** Blocks anonymous internet access completely.

### How to Run the Provisioning Script
From PowerShell:
```powershell
.\scripts\setup_remote_state.ps1 -Location "eastus" -ResourceGroupName "rg-tfstate-mgmt"
```

Or from Bash:
```bash
chmod +x ./scripts/setup_remote_state.sh
./scripts/setup_remote_state.sh eastus rg-tfstate-mgmt
```

### Configuring the Backend in Terraform
Once created, configure `environments/dev/versions.tf`:
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate-mgmt"
    storage_account_name = "<OUTPUT_STORAGE_ACCOUNT_NAME>"
    container_name       = "tfstate"
    key                  = "dev.terraform.tfstate"
  }
}
```
