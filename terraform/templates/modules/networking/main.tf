# Networking Module - VNet, Subnets, NSG, Route Tables

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vnet_cidr" {
  type = string
}

variable "subnet_cidr" {
  type = string
}

variable "enable_nat_gateway" {
  type    = bool
  default = false
}

variable "enable_private_endpoints" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}

locals {
  resource_prefix = "${var.project_name}-${var.environment}"
}

# Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "${local.resource_prefix}-vnet"
  address_space       = [var.vnet_cidr]
  location            = var.location
  resource_group_name = var.resource_group_name
  
  tags = var.tags
}

# Application Subnet
resource "azurerm_subnet" "app" {
  name                 = "${local.resource_prefix}-app-subnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_cidr]
  
  service_endpoints = [
    "Microsoft.Storage",
    "Microsoft.KeyVault",
    "Microsoft.ServiceBus",
    "Microsoft.EventHub"
  ]
  
  delegation {
    name = "delegation"
    
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}

# Private Endpoints Subnet (if enabled)
resource "azurerm_subnet" "private_endpoints" {
  count                = var.enable_private_endpoints ? 1 : 0
  name                 = "${local.resource_prefix}-pe-subnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [cidrsubnet(var.vnet_cidr, 2, 1)]
  
  private_endpoint_network_policies_enabled = false
}

# Network Security Group for App Subnet
resource "azurerm_network_security_group" "app" {
  name                = "${local.resource_prefix}-app-nsg"
  location            = var.location
  resource_group_name = var.resource_group_name
  
  # Allow inbound HTTP/HTTPS from internet
  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
  
  security_rule {
    name                       = "AllowHTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
  
  # Allow outbound traffic
  security_rule {
    name                       = "AllowOutbound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
  
  tags = var.tags
}

# Associate NSG with App Subnet
resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

# Route Table for App Subnet
resource "azurerm_route_table" "app" {
  name                = "${local.resource_prefix}-app-rt"
  location            = var.location
  resource_group_name = var.resource_group_name
  
  disable_bgp_route_propagation = false
  
  tags = var.tags
}

# Associate Route Table with App Subnet
resource "azurerm_subnet_route_table_association" "app" {
  subnet_id      = azurerm_subnet.app.id
  route_table_id = azurerm_route_table.app.id
}

# Public IP for NAT Gateway (if enabled)
resource "azurerm_public_ip" "nat" {
  count               = var.enable_nat_gateway ? 1 : 0
  name                = "${local.resource_prefix}-nat-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  
  tags = var.tags
}

# NAT Gateway (if enabled)
resource "azurerm_nat_gateway" "app" {
  count               = var.enable_nat_gateway ? 1 : 0
  name                = "${local.resource_prefix}-nat-gw"
  location            = var.location
  resource_group_name = var.resource_group_name
  
  sku_name = "Standard"
  
  tags = var.tags
}

# Associate NAT Gateway with Public IP
resource "azurerm_nat_gateway_public_ip_association" "app" {
  count                = var.enable_nat_gateway ? 1 : 0
  nat_gateway_id       = azurerm_nat_gateway.app[0].id
  public_ip_address_id = azurerm_public_ip.nat[0].id
}

# Associate NAT Gateway with Subnet
resource "azurerm_subnet_nat_gateway_association" "app" {
  count          = var.enable_nat_gateway ? 1 : 0
  subnet_id      = azurerm_subnet.app.id
  nat_gateway_id = azurerm_nat_gateway.app[0].id
}

# Outputs
output "vnet_id" {
  value = azurerm_virtual_network.main.id
}

output "vnet_name" {
  value = azurerm_virtual_network.main.name
}

output "app_subnet_id" {
  value = azurerm_subnet.app.id
}

output "app_subnet_name" {
  value = azurerm_subnet.app.name
}

output "private_endpoint_subnet_id" {
  value = try(azurerm_subnet.private_endpoints[0].id, "")
}

output "nsg_id" {
  value = azurerm_network_security_group.app.id
}

output "nat_gateway_id" {
  value = try(azurerm_nat_gateway.app[0].id, "")
}
