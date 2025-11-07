Common Terraform Security Issues and How to Fix Them (Azure)

This document outlines common security issues detected by our IaC Security Scanner workflow for Azure Cloud and provides guidance on how to fix them.

Storage Account Security
1. Encryption at Rest

Issue: Azure Storage Accounts must have encryption enabled using Microsoft-managed or customer-managed keys (CMK).

Detection:
TFSec: azure-storage-default-action-deny
Checkov: CKV_AZURE_33

Fix:

resource "azurerm_storage_account" "stgdev12345" {
  name                     = "stgdev12345"
  resource_group_name      = azurerm_resource_group.rg-dev.name
  location                 = azurerm_resource_group.rg-dev.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  enable_https_traffic_only = true

  # Encryption at rest
  infrastructure_encryption_enabled = true

  blob_properties {
    versioning_enabled = true
  }
}

2. Public Access Disabled

Issue: Storage Accounts should not allow public access to blobs or containers.

Detection:
TFSec: azure-storage-no-public-access
Checkov: CKV_AZURE_35

Fix:

resource "azurerm_storage_account" "stgdev12345" {
  # Other configuration...

  allow_blob_public_access = false
}

Network Security Groups (NSGs)
1. Open RDP/SSH Access

Issue: NSG rules should not allow RDP (3389) or SSH (22) access from 0.0.0.0/0.

Detection:
TFSec: azure-network-no-public-ingress
Checkov: CKV_AZURE_14

Fix:

resource "azurerm_network_security_rule" "ssh_rule" {
  name                        = "allow-ssh-from-office"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefixes     = ["10.0.0.0/16"]  # Replace with your IP range
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg-dev.name
  network_security_group_name = azurerm_network_security_group.nsg-dev.name
}

2. Unrestricted Outbound Traffic

Issue: NSGs should not allow all outbound traffic.

Detection:
TFSec: azure-network-no-public-egress
Checkov: CKV_AZURE_15

Fix:

resource "azurerm_network_security_rule" "allow_web_outbound" {
  name                        = "allow-web-outbound"
  priority                    = 200
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_ranges     = ["80", "443"]
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.rg-dev.name
  network_security_group_name = azurerm_network_security_group.nsg-dev.name
}

Virtual Machines (VMs)
1. Unencrypted OS/Data Disks

Issue: Azure managed disks should be encrypted with platform-managed or customer-managed keys.

Detection:
TFSec: azure-compute-disk-encryption-enabled
Checkov: CKV_AZURE_5

Fix:

resource "azurerm_windows_virtual_machine" "vm-web-dev" {
  name                = "vm-web-dev"
  resource_group_name = azurerm_resource_group.rg-dev.name
  location            = azurerm_resource_group.rg-dev.location
  size                = "Standard_B1s"
  admin_username      = "adminuser"
  admin_password      = var.admin_password
  network_interface_ids = [
    azurerm_network_interface.nic-web-dev.id,
  ]

  os_disk {
    caching                = "ReadWrite"
    storage_account_type   = "Standard_LRS"
    disk_encryption_set_id = azurerm_disk_encryption_set.diskencset-dev.id
  }
}

2. Sensitive Data in Custom Data or Metadata

Issue: Custom data or extensions should not contain secrets or credentials.

Detection:
TFSec: azure-compute-no-sensitive-info
Checkov: CKV_AZURE_2

Fix:

# Store secrets securely in Azure Key Vault
data "azurerm_key_vault_secret" "admin_password" {
  name         = "vm-admin-password"
  key_vault_id = azurerm_key_vault.kv-dev.id
}

resource "azurerm_windows_virtual_machine" "vm-web-dev" {
  # Other configuration...
  admin_password = data.azurerm_key_vault_secret.admin_password.value
}

Hard-coded Credentials

Issue: Hard-coded secrets or credentials in Terraform code.

Detection:
TFSec: azure-secrets-sensitive
Checkov: CKV_SECRET_2

Fix:

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}

# Store in Key Vault instead of tfvars
data "azurerm_key_vault_secret" "db_password" {
  name         = "db-password"
  key_vault_id = azurerm_key_vault.kv-dev.id
}

Best Practices
1. Provider Version Constraints

Issue: Missing provider version constraints may cause unexpected behavior.

Detection:
TFLint: terraform_required_providers

Fix:

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

2. Documentation

Issue: Missing or incomplete variable and output documentation.

Detection:
TFLint: terraform_documented_outputs, terraform_documented_variables

Fix:

variable "resource_group_name" {
  description = "Name of the Azure Resource Group where resources will be created"
  type        = string
}

output "vm_id" {
  description = "The ID of the created virtual machine"
  value       = azurerm_windows_virtual_machine.vm-web-dev.id
}

3. Secure Access Policies for Key Vault

Issue: Key Vault access policies should restrict access to required principals only.

Detection:
TFSec: azure-keyvault-restrict-access
Checkov: CKV_AZURE_42

Fix:

resource "azurerm_key_vault_access_policy" "kv-dev-policy" {
  key_vault_id = azurerm_key_vault.kv-dev.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_client_config.current.object_id

  secret_permissions = ["Get", "List"]
}
