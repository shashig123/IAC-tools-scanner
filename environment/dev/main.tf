# get tenant / object id for Key Vault policy
data "azurerm_client_config" "current" {}

# Resource Group
resource "azurerm_resource_group" "rg_dev" {
  name     = "rg-dev"
  location = "eastus"
}

# Storage Account with intentional issues (mirrors your example)
resource "azurerm_storage_account" "stgdev" {
  name                     = var.storage_account_name        # "stgdev12345"
  resource_group_name      = azurerm_resource_group.rg_dev.name
  location                 = azurerm_resource_group.rg_dev.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Security issue: Allowing public access (should be false)
  allow_blob_public_access = true    # insecure - should be false

  # Security issue: Missing infrastructure_encryption_enabled (CMK) - not set here

  tags = {
    Environment = var.environment
    Project     = "IaC Security Scanner Demo (Azure)"
  }
}

# Network Security Group
resource "azurerm_network_security_group" "nsg_dev" {
  name                = "nsg-dev"
  location            = azurerm_resource_group.rg_dev.location
  resource_group_name = azurerm_resource_group.rg_dev.name

  tags = {
    Environment = var.environment
  }
}

# Security issue: Open to the world on port 22 (SSH)
resource "azurerm_network_security_rule" "ssh_open" {
  name                        = "allow-ssh-all"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = "0.0.0.0/0"    # insecure - should be restricted
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.rg_dev.name
  network_security_group_name = azurerm_network_security_group.nsg_dev.name
}

# Security issue: All outbound traffic allowed (broad egress)
resource "azurerm_network_security_rule" "egress_all" {
  name                        = "allow-all-egress"
  priority                    = 200
  direction                   = "Outbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"     # insecure - should be limited
  resource_group_name         = azurerm_resource_group.rg_dev.name
  network_security_group_name = azurerm_network_security_group.nsg_dev.name
}

# Virtual Network and Subnet
resource "azurerm_virtual_network" "vnet_dev" {
  name                = "vnet-dev"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg_dev.location
  resource_group_name = azurerm_resource_group.rg_dev.name
}

resource "azurerm_subnet" "subnet_dev" {
  name                 = "subnet-dev"
  resource_group_name  = azurerm_resource_group.rg_dev.name
  virtual_network_name = azurerm_virtual_network.vnet_dev.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Network Interface
resource "azurerm_network_interface" "nic_web_dev" {
  name                = "nic-web-dev"
  location            = azurerm_resource_group.rg_dev.location
  resource_group_name = azurerm_resource_group.rg_dev.name

  ip_configuration {
    name                          = "ipconfig-web"
    subnet_id                     = azurerm_subnet.subnet_dev.id
    private_ip_address_allocation = "Dynamic"
  }
}

# Disk Encryption Set (example name)
resource "azurerm_disk_encryption_set" "diskencset_dev" {
  name                = "diskencset-dev"
  location            = azurerm_resource_group.rg_dev.location
  resource_group_name = azurerm_resource_group.rg_dev.name
  key_vault_id        = azurerm_key_vault.kv_dev.id

  identity {
    type = "SystemAssigned"
  }
}

# VM with security issues (mirrors AWS example)
resource "azurerm_linux_virtual_machine" "vm_web_dev" {
  name                = "vm-web-dev"
  resource_group_name = azurerm_resource_group.rg_dev.name
  location            = azurerm_resource_group.rg_dev.location
  size                = "Standard_B1s"
  admin_username      = "vmadmin"
  admin_password      = var.vm_admin_password            # Security issue: using password (avoid; use SSH keys)
  network_interface_ids = [
    azurerm_network_interface.nic_web_dev.id,
  ]

  # Security issue: OS disk encryption not configured via disk_encryption_set_id (demonstration)
  os_disk {
    name                 = "osdisk-vm-web-dev"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
    # disk_encryption_set_id = azurerm_disk_encryption_set.diskencset_dev.id  # not set intentionally to show issue
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-focal"
    sku       = "20_04-lts"
    version   = "latest"
  }

  # Security issue: custom_data contains sensitive information
  custom_data = base64encode("#!/bin/bash\n\necho \"db_password=${var.db_password}\" > /root/credentials.txt\n")

  tags = {
    Name        = "vm-web-dev"
    Environment = var.environment
  }
}

# Key Vault example
resource "azurerm_key_vault" "kv_dev" {
  name                        = "kv-dev"
  location                    = azurerm_resource_group.rg_dev.location
  resource_group_name         = azurerm_resource_group.rg_dev.name
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = "standard"
  soft_delete_retention_days  = 7
  purge_protection_enabled    = true
}

# Example: storing db password in Key Vault (better than hard-coding)
resource "azurerm_key_vault_secret" "db_password" {
  name         = "db-password"
  value        = var.db_password
  key_vault_id = azurerm_key_vault.kv_dev.id
}