variable "location" {
  description = "Azure region for the lab"
  default     = "West Europe"
}

variable "admin_username" {
  description = "Local admin username for the VM"
  default     = "labadmin"
}

variable "admin_password" {
  description = "Local admin password for the VM"
  type        = string
  sensitive   = true
}