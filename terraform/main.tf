resource "azurerm_resource_group" "lab_rg" {
  name     = "rg-msdefender-lab"
  location = var.location
}

# Networking
resource "azurerm_virtual_network" "lab_vnet" {
  name                = "vnet-mdelab"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.lab_rg.location
  resource_group_name = azurerm_resource_group.lab_rg.name
}

resource "azurerm_subnet" "lab_subnet" {
  name                 = "snet-mdelab"
  resource_group_name  = azurerm_resource_group.lab_rg.name
  virtual_network_name = azurerm_virtual_network.lab_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

## Create a public IP address
resource "azurerm_public_ip" "lab_pip" {
  name                = "pip-mdelab"
  resource_group_name = azurerm_resource_group.lab_rg.name
  location            = azurerm_resource_group.lab_rg.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

## Attach the public IP to the network interface
resource "azurerm_network_interface" "lab_nic" {
  name                = "nic-mdelab"
  location            = azurerm_resource_group.lab_rg.location
  resource_group_name = azurerm_resource_group.lab_rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.lab_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.lab_pip.id
  }
}

## Create a firewall (Network Security Group)
resource "azurerm_network_security_group" "lab_nsg" {
  name                = "nsg-mdelab"
  location            = azurerm_resource_group.lab_rg.location
  resource_group_name = azurerm_resource_group.lab_rg.name

  security_rule {
    name                       = "Allow-RDP"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = var.allowed_rdp_ip
    destination_address_prefix = "*"
  }
}

## Attach the firewall to the network interface
resource "azurerm_network_interface_security_group_association" "lab_nic_nsg" {
  network_interface_id      = azurerm_network_interface.lab_nic.id
  network_security_group_id = azurerm_network_security_group.lab_nsg.id
}

# Storage Account (to host Python scripts)
resource "azurerm_storage_account" "lab_storage" {
  name                     = "stmdelab${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.lab_rg.name
  location                 = azurerm_resource_group.lab_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_storage_container" "scripts" {
  name               = "scripts"
  storage_account_id = azurerm_storage_account.lab_storage.id
}

resource "azurerm_storage_blob" "lab_files" {
  for_each               = fileset("${path.module}/../lab-scripts", "**")
  name                   = each.value
  storage_account_name   = azurerm_storage_account.lab_storage.name
  storage_container_name = azurerm_storage_container.scripts.name
  type                   = "Block"
  source                 = "${path.module}/../lab-scripts/${each.value}"
}

# Generate a SAS token so the VM can securely read the private container
data "azurerm_storage_account_blob_container_sas" "scripts_sas" {
  connection_string = azurerm_storage_account.lab_storage.primary_connection_string
  container_name    = azurerm_storage_container.scripts.name
  https_only        = true
  start             = timestamp()
  expiry            = timeadd(timestamp(), "8760h") # Valid for 1 year

  permissions {
    read   = true
    add    = false
    create = false
    write  = false
    delete = false
    list   = true
  }
}

# Virtual Machine
resource "azurerm_windows_virtual_machine" "lab_vm" {
  name                  = "vm-mdelab"
  resource_group_name   = azurerm_resource_group.lab_rg.name
  location              = azurerm_resource_group.lab_rg.location
  size                  = "Standard_D2pls_v5"
  zone                  = "2"
  license_type          = "Windows_Client"
  admin_username        = var.admin_username
  admin_password        = var.admin_password
  network_interface_ids = [azurerm_network_interface.lab_nic.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsDesktop"
    offer     = "windows11preview-arm64"
    sku       = "win11-22h2-ent"
    version   = "latest"
  }
}

# Python & Script Setup Extension
resource "azurerm_virtual_machine_extension" "setup_python" {
  name                 = "SetupPythonAndLab"
  virtual_machine_id   = azurerm_windows_virtual_machine.lab_vm.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode({
    fileUris = [
      for file in fileset("${path.module}/../lab-scripts", "**") :
      "https://${azurerm_storage_account.lab_storage.name}.blob.core.windows.net/${azurerm_storage_container.scripts.name}/${file}${data.azurerm_storage_account_blob_container_sas.scripts_sas.sas}"
    ]
  })

  protected_settings = jsonencode({
    commandToExecute = "powershell -ExecutionPolicy Unrestricted -File setup.ps1"
  })

  depends_on = [azurerm_storage_blob.lab_files]
}