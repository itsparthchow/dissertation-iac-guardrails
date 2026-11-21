# Development Environment Harness (`environments/dev`)

## Overview
This directory serves as the root orchestration harness for the `dev` environment. It integrates the three reusable security-hardened modules:
- `modules/storage` (Hardened Azure Storage Account)
- `modules/nsg` (Hardened Network Security Group)
- `modules/key_vault` (Hardened Azure Key Vault)

## Local Workflow

### 1. Initialize
```bash
terraform init
```

### 2. Format & Validate
```bash
terraform fmt -check
terraform validate
```

### 3. Run Static Security Scans
```bash
# TFLint
tflint --init
tflint

# Checkov
checkov -d . --framework terraform
```

### 4. Review Plan
```bash
terraform plan -var-file="terraform.tfvars.example"
```
