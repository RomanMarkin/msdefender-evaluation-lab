output "resource_group_name" {
  description = "The name of the resource group."
  value       = azurerm_resource_group.lab_rg.name
}

output "storage_account_name" {
  description = "The dynamically generated name of the storage account hosting the scripts."
  value       = azurerm_storage_account.lab_storage.name
}

output "virtual_machine_name" {
  description = "The name of the Windows Virtual Machine."
  value       = azurerm_windows_virtual_machine.lab_vm.name
}

output "automation_account_name" {
  description = "The name of the Automation Account handling the daily start/stop schedule."
  value       = azurerm_automation_account.lab_automation.name
}

output "vm_private_ip" {
  description = "The internal IP address of the Lab VM."
  value       = azurerm_network_interface.lab_nic.private_ip_address
}

output "vm_public_ip" {
  description = "The Public IP address to connect to via RDP."
  value       = azurerm_public_ip.lab_pip.ip_address
}