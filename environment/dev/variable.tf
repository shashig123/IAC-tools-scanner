variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "storage_account_name" {
  description = "Name of the Storage Account (must be 3-24 lowercase letters/numbers)"
  type        = string
  default     = "stgdev12345"
}

variable "db_password" {
  description = "Database password (example only; do not commit secrets)"
  type        = string
  sensitive   = true
  default     = "Password123!"
}

variable "vm_admin_password" {
  description = "VM admin password (example only; avoid using passwords for VMs)"
  type        = string
  sensitive   = true
  default     = "VmPass123!"
}