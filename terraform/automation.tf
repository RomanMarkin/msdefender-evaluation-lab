resource "azurerm_automation_account" "lab_automation" {
  name                = "aa-mdelab-lifecycle"
  location            = azurerm_resource_group.lab_rg.location
  resource_group_name = azurerm_resource_group.lab_rg.name
  sku_name            = "Basic"
  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "aa_vm_contributor" {
  scope                = azurerm_resource_group.lab_rg.id
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = azurerm_automation_account.lab_automation.identity[0].principal_id
}

resource "azurerm_automation_runbook" "vm_lifecycle_runbook" {
  name                    = "Manage-LabVMState"
  location                = azurerm_resource_group.lab_rg.location
  resource_group_name     = azurerm_resource_group.lab_rg.name
  automation_account_name = azurerm_automation_account.lab_automation.name
  log_verbose             = true
  log_progress            = true
  description             = "Starts or Stops the MDE Lab VM"
  runbook_type            = "PowerShell"

  content = <<-EOT
    Param(
        [Parameter(Mandatory=$true)][ValidateSet("Start", "Stop")][string]$Action,
        [Parameter(Mandatory=$true)][string]$ResourceGroupName,
        [Parameter(Mandatory=$true)][string]$VMName
    )
    try {
        Disable-AzContextAutosave -Scope Process
        $null = Connect-AzAccount -Identity
        Write-Output "Executing $Action on VM: $VMName in RG: $ResourceGroupName"
        if ($Action -eq "Start") {
            Start-AzVM -ResourceGroupName $ResourceGroupName -Name $VMName -NoWait
        } else {
            Stop-AzVM -ResourceGroupName $ResourceGroupName -Name $VMName -Force -NoWait
        }
    } catch {
        Write-Error "Failed to change VM state: $_"
        throw
    }
  EOT
}

# Morning start schedule (weekdays at 8:00)
resource "azurerm_automation_schedule" "morning_start" {
  name                    = "Morning-VM-Start"
  resource_group_name     = azurerm_resource_group.lab_rg.name
  automation_account_name = azurerm_automation_account.lab_automation.name

  frequency               = "Week"
  interval                = 1
  timezone                = "Europe/Berlin"
  start_time              = formatdate("YYYY-MM-DD'T'08:00:00+02:00", timeadd(timestamp(), "24h"))
  week_days               = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]

  lifecycle {
    ignore_changes = [start_time]
  }
}

# Evening stop schedule (weekdays at 18:00)
resource "azurerm_automation_schedule" "evening_stop" {
  name                    = "Evening-VM-Stop"
  resource_group_name     = azurerm_resource_group.lab_rg.name
  automation_account_name = azurerm_automation_account.lab_automation.name

  frequency               = "Week"
  interval                = 1
  timezone                = "Europe/Berlin"
  start_time              = formatdate("YYYY-MM-DD'T'18:00:00+02:00", timeadd(timestamp(), "24h"))
  week_days               = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]

  lifecycle {
    ignore_changes = [start_time]
  }
}

resource "azurerm_automation_job_schedule" "job_start" {
  resource_group_name     = azurerm_resource_group.lab_rg.name
  automation_account_name = azurerm_automation_account.lab_automation.name
  schedule_name           = azurerm_automation_schedule.morning_start.name
  runbook_name            = azurerm_automation_runbook.vm_lifecycle_runbook.name
  parameters = {
    action            = "Start"
    resourcegroupname = azurerm_resource_group.lab_rg.name
    vmname            = azurerm_windows_virtual_machine.lab_vm.name
  }
}

resource "azurerm_automation_job_schedule" "job_stop" {
  resource_group_name     = azurerm_resource_group.lab_rg.name
  automation_account_name = azurerm_automation_account.lab_automation.name
  schedule_name           = azurerm_automation_schedule.evening_stop.name
  runbook_name            = azurerm_automation_runbook.vm_lifecycle_runbook.name
  parameters = {
    action            = "Stop"
    resourcegroupname = azurerm_resource_group.lab_rg.name
    vmname            = azurerm_windows_virtual_machine.lab_vm.name
  }
}