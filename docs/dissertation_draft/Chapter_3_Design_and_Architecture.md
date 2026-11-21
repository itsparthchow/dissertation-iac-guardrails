# Chapter 3: Design and Architecture

## 3.1 System Architecture Overview
The proposed framework establishes an end-to-end automated compliance and security governance pipeline for Terraform on Microsoft Azure. The architecture enforces security across three operational environments:
1. **Developer Workstation (Local Shift-Left):** Static analysis, formatting, schema validation, and linting run locally prior to code submission.
2. **CI/CD Automation Layer (GitHub Actions):** Multi-tier validation pipeline evaluating code against syntax, linting, industry benchmarks (Checkov), and custom organizational policies (Conftest/OPA) before granting deployment authorization.
3. **Cloud Infrastructure Layer (Microsoft Azure):** Hardened, least-privilege cloud landing zone containing secure resource groups, remote state storage accounts, and workload modules.

### System Architecture Diagram
```mermaid
flowchart TD
    subgraph DeveloperWorkstation ["Developer Workstation (Shift-Left)"]
        DEV["Author Terraform Code"] --> FMT["terraform fmt & validate"]
        FMT --> LOCAL_TFLINT["Local TFLint"]
        LOCAL_TFLINT --> LOCAL_CHECKOV["Local Checkov SAST"]
        LOCAL_CHECKOV --> GIT_COMMIT["Git Commit & Push"]
    end

    subgraph GitHubActions ["GitHub Actions CI/CD Framework"]
        GIT_COMMIT --> BRANCH_TRIGGER{"Branch & PR Trigger"}
        
        subgraph GuardedPipeline ["Guarded Pipeline (Gated)"]
            BRANCH_TRIGGER --> GATE1["Gate 1: fmt & validate"]
            GATE1 --> GATE2["Gate 2: TFLint Analysis"]
            GATE2 --> GATE3["Gate 3: Checkov Compliance Scan"]
            GATE3 --> GATE4["Gate 4: terraform plan & JSON export"]
            GATE4 --> GATE5["Gate 5: Conftest / OPA Policy Evaluation"]
            GATE5 --> GATE6["Gate 6: Environment Manual Reviewer Approval"]
            GATE6 --> APPLY["terraform apply (via OIDC Federated Auth)"]
        end

        subgraph BaselinePipeline ["Baseline Pipeline (Unguarded Control)"]
            BRANCH_TRIGGER -.-> BASE_PLAN["terraform plan"]
            BASE_PLAN -.-> BASE_APPLY["terraform apply (Unguarded)"]
        end
    end

    subgraph AzureCloud ["Microsoft Azure Cloud Platform"]
        APPLY --> AZ_STATE[("Protected Remote State Storage\n(TLS 1.2, Versioning, Soft Delete)")]
        APPLY --> AZ_RESOURCES["Target Resources\n- Hardened Storage Account\n- Secure NSG\n- Enterprise Key Vault"]
        BASE_APPLY -.-> VULN_DEPLOY["Potential Misconfiguration Escapes"]
    end

    style GuardedPipeline fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px
    style BaselinePipeline fill:#ffebee,stroke:#c62828,stroke-width:2px
    style AzureCloud fill:#e1f5fe,stroke:#0277bd,stroke-width:2px
```

---

## 3.2 Defense-in-Depth Pipeline Security Model
Security guardrails are layered across six progressive validation gates, ensuring that violations are intercepted at the earliest possible stage:

```mermaid
sequenceDiagram
    autonumber
    actor Dev as Developer
    participant Git as Git Repo
    participant CI as GitHub Actions Runner
    participant OPA as Conftest (OPA)
    participant Approver as Security Reviewer
    participant Azure as Microsoft Azure

    Dev->>Git: Push Commit / PR
    Git->>CI: Trigger Workflow
    CI->>CI: Gate 1: Check formatting & syntax validity
    CI->>CI: Gate 2: Run TFLint (Structure & Cloud Best Practices)
    CI->>CI: Gate 3: Run Checkov (CIS Benchmark SAST)
    alt Checkov Violation Detected
        CI-->>Dev: Scan Failed: Blocking PR
    else Checkov Clean
        CI->>CI: Gate 4: Generate terraform plan (-out=tfplan)
        CI->>CI: Convert plan to JSON (terraform show -json)
        CI->>OPA: Gate 5: Evaluate Plan JSON against Rego Policies
        alt OPA Policy Violation
            OPA-->>Dev: Policy Rejection (e.g. Disapproved Region, Missing Owner Tag)
        else Policy Passed
            CI->>Approver: Gate 6: Request Environment Deployment Approval
            Approver->>CI: Manual Sign-off Granted
            CI->>Azure: Authenticate via OIDC Federated Credential
            CI->>Azure: Execute terraform apply
            Azure-->>CI: Deployment Successful
        end
    end
```

---

## 3.3 Module Design Specifications

### 3.3.1 Secure Storage Module (`modules/storage`)
- **Primary Objective:** Provide secure, immutable object storage with zero public internet exposure.
- **Hardened Defaults:**
  - `min_tls_version = "TLS1_2"`: Enforces modern cipher suites and TLS 1.2+ protocol.
  - `https_traffic_only_enabled = true`: Rejects all unencrypted plain HTTP transport.
  - `allow_nested_items_to_be_public = false`: Prevents individual blobs from inheriting public accessibility.
  - `public_network_access_enabled = false`: Disables public ingress endpoints.
  - `infrastructure_encryption_enabled = true`: Enables 256-bit AES double-encryption.
  - `shared_access_key_enabled = false`: Forces authentication through Entra ID RBAC.
  - `blob_properties`: Enables continuous blob versioning and 14-day soft delete retention.
- **Variable Syntactic Guardrails:**
  - Storage name constrained to `^[a-z0-9]{3,24}$`.
  - Account tier constrained to `["Standard", "Premium"]`.
  - Replication options constrained to standard Azure redundancy profiles (`LRS`, `GRS`, `RAGRS`, `ZRS`).

### 3.3.2 Secure Network Security Group Module (`modules/nsg`)
- **Primary Objective:** Enforce zero-trust network boundaries and eliminate ingress exposure on sensitive administration ports.
- **Syntactic Variable Lockdown:**
  - The module implements a native Terraform `validation {}` block that programmatically inspects every rule object in `custom_rules`.
  - Rules attempting to set `direction = "Inbound"`, `access = "Allow"`, and `source_address_prefix = "0.0.0.0/0"` or `"*"` or `"Internet"` for port 22 (SSH), port 3389 (RDP), or wildcard `*` are rejected during initial `terraform validate` and `terraform plan`.
- **Baseline Defense Rule:**
  - An explicit `DenyAllInboundExplicit` rule is deployed at priority `4096` to guarantee a strict default-deny security stance.

### 3.3.3 Secure Key Vault Module (`modules/key_vault`)
- **Primary Objective:** Provide tamper-resistant, highly available secrets and key storage with disaster recovery protections.
- **Hardened Defaults:**
  - `purge_protection_enabled = true`: Prevents irreversible deletion of cryptographic secrets.
  - `soft_delete_retention_days = 90`: Maximizes the recovery retention window.
  - `rbac_authorization_enabled = true`: Replaces legacy access policies with granular Azure RBAC assignments.
  - `public_network_access_enabled = false`: Blocks all unauthorized public internet traffic.
  - `enabled_for_disk_encryption = true`: Permitted for VM volume encryption.
- **Variable Syntactic Guardrails:**
  - Vault name constrained to `^[a-zA-Z][a-zA-Z0-9-]{1,22}[a-zA-Z0-9]$`.
  - Tenant ID validated against standard 36-character UUID/GUID regular expressions.

---

## 3.4 Threat Model (STRIDE Analysis)

| STRIDE Threat Category | Threat Description in IaC Context | Mitigation Implemented in Architecture |
|---|---|---|
| **Spoofing** | Attacker impersonates CI/CD pipeline runner to deploy unverified infrastructure. | OIDC Federated Credentials with GitHub Actions repository, branch, and environment claims. |
| **Tampering** | Malicious injection of insecure parameters (e.g. open ports, disabled TLS) into IaC definitions. | Mandatory static analysis gates (Checkov + OPA Rego) and required branch protection rules. |
| **Repudiation** | Changes deployed without audit trail or attribution to author. | Version-controlled Git commits signed with committer identities; automated plan logs; mandatory tags (`Owner`, `Project`). |
| **Information Disclosure** | Plaintext state files leaking passwords, connection strings, and certificates. | State storage account with infrastructure double encryption, disabled public access, and strict `.gitignore` rules. |
| **Denial of Service** | Rogue actor purges Key Vault or deletes live state storage account. | Key Vault purge protection enabled; Storage soft delete enabled (14 days); blob versioning enabled. |
| **Elevation of Privilege** | Overly permissive Service Principal credentials granting contributor rights across entire tenant. | Least-privilege Azure RBAC roles scoped strictly to designated target resource group. |

---

## 3.5 Remote State Architecture
The Terraform state file (`.tfstate`) serves as the single source of truth mapping declared manifests to physical cloud resources. To protect this critical asset:
- State is isolated in a dedicated management resource group (`rg-tfstate-mgmt`).
- The backend storage container (`tfstate`) is configured with blob versioning, enabling rollback to past snapshots in the event of state corruption.
- In-transit encryption is enforced via HTTPS and TLS 1.2+.
- Soft delete retention guarantees a 14-day recovery window if state objects are targeted for malicious deletion.
