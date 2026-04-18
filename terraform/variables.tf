variable "location" {
  description = "Azure region for the lab"
  default     = "East US"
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

variable "allowed_rdp_ip" {
  description = "The public IP address from witch it is allowed to RDP into the VM for debug purposes"
  type        = string
}