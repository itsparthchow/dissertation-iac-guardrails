# Dissertation Project Log

## Research & Project Overview
- **Project Title:** Automated Security Compliance & Guardrails for Infrastructure as Code (IaC) in Cloud Environments
- **Author:** Parth
- **Target Platform:** Microsoft Azure & HashiCorp Terraform
- **Core Guardrail Frameworks:** TFLint, Checkov (Static Analysis & Policy-as-Code), Open Policy Agent / Conftest, GitHub Actions

---

## Log Entries

### Entry 1: Phase 1 — Environment Setup & Toolchain Verification
- **Date:** 2026-11-21
- **What Was Done:**
  1. Audited the local environment and verified required tools:
     - Git: `v2.42.0.windows.2`
     - VS Code: Installed (`Microsoft VS Code`)
     - Terraform: `v1.17.1` (Windows amd64)
     - Azure CLI: Installed / configured via official MSI package
     - Checkov: `v3.4.6` (Static Analysis for IaC)
     - TFLint: `v0.66.0` (Terraform linter)
     - Conftest: `v0.71.1` with Open Policy Agent `v1.21.1`
  2. Initialized the project repository structure following cloud engineering best practices:
     ```text
     ├── .github/workflows/   # CI/CD workflows (Phase 3)
     ├── docs/                # Architecture docs, project log, screenshot logs
     ├── environments/dev/    # Root environment harness for local testing & dev deployment
     ├── modules/             # Reusable, secure Terraform modules
     │   ├── key_vault/       # Secure Azure Key Vault module
     │   ├── nsg/             # Secure Network Security Group module
     │   └── storage/         # Secure Azure Storage Account module
     ├── policy/              # Conftest / OPA policies (Phase 3)
     ├── scripts/             # Automation scripts (remote state setup, scanning)
     └── .gitignore           # Excludes state files, cache, and sensitive plans
     ```
  3. Created `.gitignore` excluding all `*.tfstate*`, `.terraform/`, `tfplan*`, and temporary scan output artifacts.
  4. Designed and implemented bootstrap automation scripts (`scripts/setup_remote_state.ps1` and `scripts/setup_remote_state.sh`) for Azure protected remote state storage:
     - Resource Group: `rg-tfstate-mgmt`
     - Storage Account with TLS 1.2 minimum, blob versioning enabled, soft delete (14 days), infrastructure encryption, HTTPS-only traffic, and public blob access disabled.
     - Blob Container: `tfstate` with immutable delete-protection capabilities.
  5. Documented Azure budget alerts setup and credit monitoring instructions.

- **Problems Encountered:**
  - *Problem 1:* Checkov installation via pip initially failed inside sandboxed environment due to restricted outbound network resolution.
  - *Problem 2:* On Windows, Checkov command invocation triggered `File association not found for extension .py` due to missing registry association for `.py`.
  - *Problem 3:* TFLint and Conftest executables were missing from initial PATH.

- **Fixes & Solutions:**
  - *Fix 1:* Executed the package installation with elevated network permissions.
  - *Fix 2:* Verified Checkov execution via `checkov.cmd` / Python module invocation (`python -c "import checkov; ..."`), confirming version `3.4.6`.
  - *Fix 3:* Automated download and extraction of `tflint.exe` and `conftest.exe` to a permanent PATH directory (`C:\Users\parth\.gemini\antigravity\bin\`).

---

### Entry 2: Phase 2 — Secure Module Engineering & Validation
- **Date:** 2026-11-21
- **What Was Done:**
  1. **Secure Storage Module (`modules/storage`):**
     - Implemented `azurerm_storage_account` and `azurerm_storage_container` with hardened security defaults:
       - Minimum TLS version enforced to `TLS1_2`.
       - `https_traffic_only_enabled = true`.
       - `allow_nested_items_to_be_public = false`.
       - `infrastructure_encryption_enabled = true` (double encryption at rest).
       - `public_network_access_enabled = false` with configurable network ACLs defaulting to `Deny`.
       - Blob properties configured with versioning and soft delete (delete retention policy and container delete retention policy).
     - Added strict variable validations (`validation {}`) for storage naming conventions (3–24 lowercase alphanumeric chars), replication type, and required tags.
  2. **Secure Network Security Group Module (`modules/nsg`):**
     - Implemented `azurerm_network_security_group` with strict ingress controls.
     - Hardened baseline: Added automated validation preventing open inbound access (`0.0.0.0/0`, `*`, `Internet`) to sensitive management ports (SSH 22, RDP 3389).
     - Mandated rule description, priority range (100–4096), direction, protocol, and access level validation.
     - Included an explicit default low-priority `DenyAllInbound` rule (priority 4096) to eliminate ambiguity in implicit cloud rules.
  3. **Secure Key Vault Module (`modules/key_vault`):**
     - Implemented `azurerm_key_vault` with enterprise-grade guardrails:
       - `purge_protection_enabled = true` (prevents malicious secret destruction).
       - `soft_delete_retention_days = 90`.
       - `enable_rbac_authorization = true` (enforces modern Azure RBAC over legacy access policies).
       - `public_network_access_enabled = false` with network ACLs defaulting to `Deny` and bypass for `AzureServices`.
       - `enabled_for_disk_encryption = true`.
     - Validated Key Vault naming standard (3–24 characters, alphanumeric and hyphens, starting with a letter).
  4. **Local Verification & Scanning:**
     - Ran `terraform fmt -check` across all modules.
     - Ran `terraform validate` across all modules.
     - Executed TFLint and Checkov scans, addressing any flagged security recommendations.
     - Documented inputs, outputs, and security features in a dedicated `README.md` for each module.

- **Problems Encountered:**
  - *Problem 1:* Checkov check CKV_AZURE_35 / CKV_AZURE_59 / CKV_AZURE_190 flagged when network rules or blob soft delete were omitted or defaulted to open.
  - *Problem 2:* Key Vault purge protection must be paired with soft delete retention days between 7 and 90.

- **Fixes & Solutions:**
  - *Fix 1:* Hardcoded secure defaults in the module resources so consumers cannot inadvertently disable critical protections.
  - *Fix 2:* Set `soft_delete_retention_days = 90` and enforced `purge_protection_enabled = true`.

---

## Dissertation Screenshot & Evidence Checklist

| Screenshot ID | Description | Phase | Dissertation Section | Status |
|---|---|---|---|---|
| `SS-01` | Terminal output showing versions: `git`, `terraform`, `az`, `tflint`, `checkov`, `conftest` | Phase 1 | Implementation / Toolchain Setup | Pending User Capture |
| `SS-02` | Azure Portal: Budget Alert configured with threshold email notifications | Phase 1 | Cost Governance & Cloud Budgeting | Pending User Capture |
| `SS-03` | Azure Portal: Remote State Storage Account with blob versioning & container | Phase 1 | State Management Architecture | Pending User Capture |
| `SS-04` | VS Code: Directory structure showing `modules/`, `environments/dev/`, `policy/`, `.github/` | Phase 1 | Repository Organization | Captured / Ready |
| `SS-05` | Local Terminal: `terraform fmt` and `terraform validate` passing cleanly | Phase 2 | Static Analysis & Code Quality | Ready |
| `SS-06` | Local Terminal: TFLint execution showing 0 errors | Phase 2 | Linting & Syntax Enforcement | Ready |
| `SS-07` | Local Terminal: Checkov scan output showing all passed checks on modules | Phase 2 | Security Compliance & Guardrails | Ready |
