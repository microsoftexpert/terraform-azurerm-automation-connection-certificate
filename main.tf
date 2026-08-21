resource "azurerm_automation_connection_certificate" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name

  # The parent is identified by name plus resource group rather than by ID -- the older
  # azurerm pattern. Nothing here can confirm the two agree.
  automation_account_name = var.automation_account_name

  # A reference to an azurerm_automation_certificate in the same account, by name. No secret
  # material passes through this resource.
  automation_certificate_name = var.automation_certificate_name

  # A stored field value of the connection asset, naming where the certificate lives. This is
  # resource data, not provider configuration -- see the variable description.
  subscription_id = var.subscription_id

  description = var.description

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
