# Phase 3 Complete Setup Guide: Azure Portal, Remote State, OIDC & GitHub Pipeline

This guide covers every step needed in the **Azure Portal** and **GitHub** to wire up the guarded pipeline in [.github/workflows/iac-pipeline.yml](file:///c:/Users/parth/OneDrive/Desktop/Dissertation%20Project/.github/workflows/iac-pipeline.yml).

---

## Part 1: What to Create in Azure Portal for Remote State

1. **Create a Resource Group** for state management:
   - **Name:** `rg-tfstate-mgmt`
   - **Region:** `East US`
2. **Create a Storage Account** inside `rg-tfstate-mgmt`:
   - **Name:** globally unique lowercase name (e.g., `sttfstateparth01`)
   - **Redundancy:** `Locally-redundant storage (LRS)`
   - **Security settings (Networking / Data protection tabs):**
     - Enable **Secure transfer required** (HTTPS only) and **Minimum TLS version = Version 1.2**
     - Disable **Allow enabling anonymous access on individual containers**
     - Enable **Versioning for blobs** and **Soft delete for blobs & containers** (14 days)
3. **Create a Blob Container** inside that storage account:
   - Open **Data storage -> Containers -> + Container**
   - **Name:** `tfstate`, **Anonymous access level:** `Private`

*(Shortcut: running `.\scripts\setup_remote_state.ps1` creates all three automatically.)*

---

## Part 2: What to Create in Azure Portal for OIDC & Least-Privilege RBAC

1. **Create the Target Resource Group** for your workload resources:
   - **Name:** `rg-guardrails-dev` (in `East US`) — referenced by `data "azurerm_resource_group" "dev"` in [environments/dev/main.tf](file:///c:/Users/parth/OneDrive/Desktop/Dissertation%20Project/environments/dev/main.tf).
2. **Register an Entra ID Application:**
   - Open **Microsoft Entra ID -> App registrations -> + New registration**
   - **Name:** `sp-iac-guardrails-github` -> click **Register**
   - From **Overview**, note:
     - **Application (client) ID** -> `AZURE_CLIENT_ID`
     - **Directory (tenant) ID** -> `AZURE_TENANT_ID`
3. **Add Federated Credentials (for passwordless OIDC):**
   - Inside the app, open **Certificates & secrets -> Federated credentials -> + Add credential**
   - **Federated credential scenario:** `GitHub Actions deploying Azure resources`
   - Enter your **Organization/Username** and **Repository**, then create 3 credentials:
     1. **Entity type: Branch** -> `master` (or `main`) — used by `plan` on push
     2. **Entity type: Pull request** — used by `plan` on PRs
     3. **Entity type: Environment** -> `dev` — used by `apply` in the `dev` environment
4. **Assign Least-Privilege RBAC Roles:**
   - **Workload permissions:** Open `rg-guardrails-dev` -> **Access control (IAM) -> + Add -> Add role assignment** -> **Contributor** -> assign to `sp-iac-guardrails-github`.
   - **Remote state permissions:** Open `rg-tfstate-mgmt` (or your state storage account) -> **Access control (IAM) -> + Add -> Add role assignment** -> **Storage Blob Data Contributor** -> assign to `sp-iac-guardrails-github`.
   - Copy your **Subscription ID** from Subscriptions **Overview** -> `AZURE_SUBSCRIPTION_ID`.

*(Shortcut: running `.\scripts\setup_oidc.ps1 -GitHubRepo "YOUR_USERNAME/YOUR_REPO"` automates all of Part 2.)*

---

## Part 3: Where to Put OIDC & Remote State Details in GitHub

In your GitHub repository -> **Settings -> Secrets and variables -> Actions**:

### 1. **Secrets** tab (New repository secret)
| Secret Name | Value | Used By |
|---|---|---|
| `AZURE_CLIENT_ID` | App Registration Application (client) ID | `azure/login@v2` & `ARM_CLIENT_ID` |
| `AZURE_TENANT_ID` | Entra ID Directory (tenant) ID | `azure/login@v2`, `ARM_TENANT_ID`, `var.tenant_id` |
| `AZURE_SUBSCRIPTION_ID` | Azure Subscription ID | `azure/login@v2` & `ARM_SUBSCRIPTION_ID` |

### 2. **Variables** tab (New repository variable)
| Variable Name | Example Value | Used By |
|---|---|---|
| `TFSTATE_RESOURCE_GROUP` | `rg-tfstate-mgmt` | `terraform init -backend-config` |
| `TFSTATE_STORAGE_ACCOUNT` | `sttfstateparth01` | `terraform init -backend-config` |
| `TFSTATE_CONTAINER` | `tfstate` | `terraform init -backend-config` |

These plug directly into [environments/dev/versions.tf](file:///c:/Users/parth/OneDrive/Desktop/Dissertation%20Project/environments/dev/versions.tf) (`backend "azurerm" {}`) inside the `plan` and `apply` jobs of [.github/workflows/iac-pipeline.yml](file:///c:/Users/parth/OneDrive/Desktop/Dissertation%20Project/.github/workflows/iac-pipeline.yml) using `use_azuread_auth=true` (passwordless Entra ID OIDC).

---

## Part 4: Create GitHub Environment with Required Reviewer

1. Go to GitHub **Settings -> Environments -> New environment**.
2. Name it **`dev`**.
3. Check **Required reviewers**, add your GitHub username, and click **Save protection rules**.

---

## How OIDC Works in the Pipeline

1. The workflow sets `permissions: id-token: write`.
2. In `4. Plan` and `8. Apply`, `azure/login@v2` requests a short-lived signed JWT from GitHub (`ACTIONS_ID_TOKEN_REQUEST_URL`) containing the repo, branch/PR/environment claims.
3. Microsoft Entra ID verifies the JWT against the **Federated credentials** on `sp-iac-guardrails-github` and issues a temporary access token—no client secrets or storage account keys are ever stored in GitHub.
4. `ARM_USE_OIDC=true` and `ARM_USE_AZUREAD=true` instruct Terraform's `azurerm` provider and `azurerm` remote state backend to authenticate with that OIDC token.
