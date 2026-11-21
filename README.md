# Automated Security Compliance & Guardrails for IaC (Azure + Terraform)

## Dissertation Project Overview
This repository implements an automated security compliance and policy-as-code evaluation framework for Infrastructure as Code (IaC) targeting Microsoft Azure. The project investigates how shift-left static analysis, policy enforcement, and pipeline gates prevent cloud security misconfigurations and improve security posture.

## Repository Architecture
```text
.
├── .github/
│   └── workflows/          # GitHub Actions CI/CD pipelines (Phase 3)
├── docs/
│   ├── project_log.md      # Comprehensive project execution log & evidence
│   └── remote_state_and_budget_guide.md  # State setup & cost governance guide
├── environments/
│   └── dev/                # Integration harness & test environment
├── modules/
│   ├── key_vault/          # Hardened Azure Key Vault module
│   ├── nsg/                # Hardened Network Security Group module
│   └── storage/            # Hardened Azure Storage Account module
├── policy/                 # Conftest / OPA Rego policies (Phase 3)
├── scripts/
│   ├── setup_remote_state.ps1  # Remote state bootstrap script (PowerShell)
│   └── setup_remote_state.sh   # Remote state bootstrap script (Bash)
├── .gitignore              # Ignores state, cache, plan files
├── .tflint.hcl             # TFLint configuration for Azure ruleset
└── README.md
```

## Security Modules Overview (Phase 2 Deliverable)

### 1. Storage Account (`modules/storage`)
- **TLS 1.2+ Enforced:** `min_tls_version = "TLS1_2"`
- **HTTPS-Only Traffic:** `https_traffic_only_enabled = true`
- **Disabled Public Access:** `allow_nested_items_to_be_public = false`
- **Zero Trust Network:** `network_rules { default_action = "Deny" }`
- **Data Protection:** Blob versioning enabled, soft delete (14 days) on blobs and containers
- **Identity First:** `shared_access_key_enabled = false` requiring Entra ID RBAC

### 2. Network Security Group (`modules/nsg`)
- **Syntactic Lockdown:** Strict Terraform `validation {}` blocks blocking any ingress rule allowing SSH (22), RDP (3389), or wildcard (`*`) from `0.0.0.0/0`, `*`, or `Internet`.
- **Explicit Deny Baseline:** Automatically provisions an explicit `DenyAllInboundExplicit` rule at priority 4096.

### 3. Key Vault (`modules/key_vault`)
- **Ransomware / Destruction Protection:** `purge_protection_enabled = true`
- **Soft Delete Retention:** Maximum 90-day retention window
- **Modern Access Model:** `enable_rbac_authorization = true`
- **Network Isolation:** `network_acls` block defaulting to `Deny` with `AzureServices` bypass

## Local Quality & Security Scanning
Run local scans across the modules:
```bash
# 1. Format check
terraform fmt -check -recursive

# 2. Validation & plan on environment
cd environments/dev
terraform init
terraform validate
terraform plan -var-file="terraform.tfvars.example"

# 3. Linting
tflint --recursive

# 4. Checkov Security Scan
checkov -d ../../modules --framework terraform
```
