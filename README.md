# Azure IaC Security Scanner Project (Terraform)

This repository demonstrates Infrastructure as Code (IaC) security scanning and validation for Azure Cloud using Terraform.  
It includes examples of common misconfigurations, best practice fixes, and an automated GitHub Actions workflow for continuous security checks.

---

## Project Overview

This project is designed to detect and prevent Terraform security misconfigurations using the following tools:

| Tool | Purpose | Language |
|------|----------|-----------|
| TFSec | Detect insecure Terraform configurations | Go |
| TFLint | Enforce Terraform best practices and standards | Go |
| Checkov | Deep IaC scanning for Azure, AWS, and GCP | Python |
| Terraform CLI | Validate and plan IaC code | Go |

The workflow runs automatically on each push or pull request to the `main` branch.

---

## Folder Structure

azure-iac-security/
│
├── main.tf # Terraform configuration (resources for Azure)
├── variables.tf # Input variable definitions
├── terraform.tfvars # Dev environment variable values
│
├── README.md # Project documentation (this file)
│
└── .github/
└── workflows/
└── iac-security-scan.yml # GitHub Actions workflow for IaC security scan

markdown
Copy code

You can later add `environments/dev`, `environments/prod` folders if you want separate pipelines.

---

## How It Works

### 1. Terraform Configuration
- `main.tf` defines Azure resources such as:
  - Resource Group (`rg-dev`)
  - Storage Account (`stgdev12345`)
  - Network Security Group (`nsg-dev`)
  - Virtual Machine (`vm-web-dev`)
  - Key Vault (`kv-dev`)

- Some configurations are intentionally insecure for demo (e.g., open SSH port, public blob access, hardcoded secrets).

### 2. Security Scanning Workflow
The GitHub Actions pipeline (`iac-security-scan.yml`) automatically:
1. Installs Terraform, TFLint, TFsec, and Checkov
2. Initializes and validates Terraform code
3. Runs all IaC security scanners
4. Uploads reports as GitHub artifacts (`tfsec-report.json`, `checkov-report.json`, etc.)

---

## Running Locally

### Prerequisites
- Terraform CLI
- Azure CLI
- TFSec
- TFLint
- Checkov

### Steps

```bash
# Clone repo
git clone https://github.com/<your-username>/azure-iac-security.git
cd azure-iac-security

# Initialize terraform
terraform init -backend=false

# Validate configuration
terraform validate

# Run security scans locally
tflint
tfsec .
checkov -d .
Reports will be shown in your terminal or can be exported as JSON.

Automated Workflow (GitHub Actions)
File: .github/workflows/iac-security-scan.yml
This workflow:

Runs on every push or PR to main

Executes TFLint, TFsec, and Checkov sequentially

Runs Terraform init, validate, and plan

Uploads scan reports as artifacts for review

By default, all scanners use continue-on-error: true,
so the pipeline never stops early — it completes all scans and uploads reports even if findings exist.

GitHub Secrets Configuration
To enable secure Terraform execution and Azure access:

Secret Name	Purpose
AZURE_CREDENTIALS	JSON output from az ad sp create-for-rbac --sdk-auth (used by azure/login@v1)
TF_VAR_db_password	Optional Terraform sensitive variable (example only)
TF_VAR_vm_admin_password	Optional Terraform sensitive variable

Never commit sensitive data in terraform.tfvars to your repo.

Best Practices Summary

Always enable encryption for Azure resources (Storage, Disk, Key Vault)

Never allow 0.0.0.0/0 for SSH or RDP access

Avoid hard-coded secrets in Terraform code or tfvars

Use Key Vault and environment variables for secrets

Lock Terraform provider and version (required_providers)

Document variables and outputs for all modules