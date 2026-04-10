terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=4.1.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "3e732f06-c677-4b2d-80e7-54958d1408a9"
}

resource "azurerm_resource_group" "secure_vnet_rg" {
  name     = "secure_vnet_environment"
  location = "westus"
}

resource "azurerm_virtual_network" "vnet" {
  name                = "secure_vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.secure_vnet_rg.location
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name
}

#1. Subnets
#Web
resource "azurerm_subnet" "subnet_web" {
  name                 = "secure_subnet_web"
  resource_group_name  = azurerm_resource_group.secure_vnet_rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Web Network Security group
resource "azurerm_network_security_group" "nsg_web" {
  name                = "NSG_Web"
  location            = azurerm_resource_group.secure_vnet_rg.location
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name

  security_rule {
    name                       = "web-only"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
#Deny everything else rule
  security_rule {
    name                       = "deny-web"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "association_web" {
  subnet_id                 = azurerm_subnet.subnet_web.id
  network_security_group_id = azurerm_network_security_group.nsg_web.id
}

#App
resource "azurerm_subnet" "subnet_app" {
  name                 = "secure_subnet_app"
  resource_group_name  = azurerm_resource_group.secure_vnet_rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}

#App Network Security group
resource "azurerm_network_security_group" "nsg_app" {
  name                = "NSG_App"
  location            = azurerm_resource_group.secure_vnet_rg.location
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name

  security_rule {
    name                       = "app-only"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["8080", "5000", "443"]
    source_address_prefix      = "10.0.1.0/24"
    destination_address_prefix = "*"
  }

  #Deny everything else rule
  security_rule {
    name                       = "deny-app"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "association_app" {
  subnet_id                 = azurerm_subnet.subnet_app.id
  network_security_group_id = azurerm_network_security_group.nsg_app.id
}

#DB
resource "azurerm_subnet" "subnet_db" {
  name                 = "secure_subnet_db"
  resource_group_name  = azurerm_resource_group.secure_vnet_rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.3.0/24"]
}

#DB Network Security group
resource "azurerm_network_security_group" "nsg_db" {
  name                = "NSG_DB"
  location            = azurerm_resource_group.secure_vnet_rg.location
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name

  security_rule {
    name                       = "db-only"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["3306", "5432"]
    source_address_prefix      = "10.0.2.0/24"
    destination_address_prefix = "*"
  }

  #Deny everything else rule
  security_rule {
    name                       = "deny-all-else"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "association_db" {
  subnet_id                 = azurerm_subnet.subnet_db.id
  network_security_group_id = azurerm_network_security_group.nsg_db.id
}

#2. Internet Access
#Public IP
resource "azurerm_public_ip" "p_ip" {
  name                = "Public_IP1"
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name
  location            = azurerm_resource_group.secure_vnet_rg.location
  allocation_method   = "Static"
}
#Network Interface
resource "azurerm_network_interface" "ni" {
  name                = "Network_Interface_1"
  location            = azurerm_resource_group.secure_vnet_rg.location
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet_web.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.p_ip.id
  }
}
#VM
resource "azurerm_linux_virtual_machine" "VM" {
  name                = "VM"
  resource_group_name = azurerm_resource_group.secure_vnet_rg.name
  location            = azurerm_resource_group.secure_vnet_rg.location
  size                = "Standard_D2s_v3"
  admin_username      = "adminuser"
  network_interface_ids = [
    azurerm_network_interface.ni.id,
  ]

  admin_password = "adminuser123!@#"
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
  
}

output "public_ip_address" {
  value = azurerm_public_ip.p_ip.ip_address
}