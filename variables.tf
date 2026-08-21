variable "name" {
  type        = string
  description = <<-EOT
    The Automation Connection's name. Required and force-new.

    RUNBOOKS LOOK THIS ASSET UP BY NAME, with `Get-AutomationConnection -Name <name>`, so the name is an interface rather than a
    label. Changing it replaces the connection and silently breaks every runbook that referenced the old one -- and because
    that lookup happens at runbook execution time, nothing in a plan or an apply will show the break.

    THE HISTORICAL NAME `AzureRunAsConnection` IS THE ONE MOST RUNBOOKS EXPECT, because it is what the retired Run As account
    feature created automatically. Reusing it is how an existing runbook keeps working; it is also a sign the runbook should be
    migrated to a managed identity instead.
  EOT

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "name must not be empty."
  }

  validation {
    condition     = !startswith(trimspace(var.name), "/subscriptions/")
    error_message = "name looks like a Resource ID, but this argument takes the connection's NAME -- the string a runbook passes to Get-AutomationConnection."
  }
}

variable "resource_group_name" {
  type        = string
  description = <<-EOT
    The resource group holding the Automation Account. Required and force-new.

    This module does not create the resource group.
  EOT

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty."
  }

  validation {
    condition     = !startswith(trimspace(var.resource_group_name), "/subscriptions/")
    error_message = "resource_group_name looks like a Resource ID, but this argument takes the resource group's NAME."
  }
}

variable "automation_account_name" {
  type        = string
  description = <<-EOT
    The Automation Account the connection is created in. Required and force-new.

    NOTE THIS RESOURCE TAKES THE ACCOUNT'S NAME PLUS A RESOURCE GROUP RATHER THAN ITS ID, which is the older azurerm pattern.
    So the parent is identified by two arguments that must agree, and nothing here can confirm they do -- an account name that
    does not exist in that resource group fails at apply, not at plan.
  EOT

  validation {
    condition     = length(trimspace(var.automation_account_name)) > 0
    error_message = "automation_account_name must not be empty."
  }

  validation {
    condition     = !startswith(trimspace(var.automation_account_name), "/subscriptions/")
    error_message = "automation_account_name looks like a Resource ID, but this argument takes the Automation Account's NAME. The resource group is a separate argument."
  }
}

variable "automation_certificate_name" {
  type        = string
  description = <<-EOT
    The name of the Automation Certificate asset this connection points at. Required, and it updates in place.

    THIS IS A REFERENCE, NOT A CERTIFICATE. The connection stores the certificate asset's NAME; the certificate itself -- and
    its private key -- lives in an `azurerm_automation_certificate` in the same Automation Account, which is why no secret
    material passes through this module at all.

    THE CERTIFICATE MUST ALREADY EXIST IN THE SAME AUTOMATION ACCOUNT, and nothing here verifies that. A connection naming a
    certificate that is absent is created successfully and fails when a runbook tries to authenticate with it.

    NOTE A CERTIFICATE-BASED CONNECTION IS A RENEWAL OBLIGATION. Run As certificates were valid for one month, and Microsoft cited
    exactly that renewal overhead as a reason to move to managed identities, which have no certificate to rotate.
  EOT

  validation {
    condition     = length(trimspace(var.automation_certificate_name)) > 0
    error_message = "automation_certificate_name must not be empty."
  }

  validation {
    condition     = !startswith(trimspace(var.automation_certificate_name), "/subscriptions/")
    error_message = "automation_certificate_name looks like a Resource ID, but this argument takes the Automation Certificate's NAME within the same Automation Account."
  }

  # A thumbprint where a name is wanted is the plausible confusion, since the sibling
  # service-principal connection type takes a thumbprint instead.
  validation {
    condition     = !can(regex("^[0-9a-fA-F]{40}$", trimspace(var.automation_certificate_name)))
    error_message = "automation_certificate_name looks like a 40-character SHA-1 certificate THUMBPRINT rather than an asset name. A thumbprint is what azurerm_automation_connection_service_principal takes; this connection type takes the name of an azurerm_automation_certificate in the same Automation Account."
  }
}

variable "subscription_id" {
  type        = string
  description = <<-EOT
    The ID of the subscription where the Automation Certificate exists. Required, and it updates in place.

    NOTE THIS IS RESOURCE DATA, NOT PROVIDER CONFIGURATION, which is why it appears as a module variable at all. This suite
    does not accept `subscription_id` as an input anywhere it means "which subscription to deploy into" -- that is the caller's
    provider block. Here the provider requires it as a stored FIELD VALUE of the connection asset: it is one of the two
    properties a runbook reads back at execution time, and it names where the certificate lives rather than where this resource
    is created. The distinction is the same one that lets a module accept a `location` value for the resource it creates.

    IT IS A BARE GUID, not a Resource ID -- `00000000-0000-0000-0000-000000000000`, with no `/subscriptions/` prefix.
  EOT

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", trimspace(var.subscription_id)))
    error_message = "subscription_id must be a bare subscription GUID such as \"00000000-0000-0000-0000-000000000000\". NOTE it is NOT a Resource ID: pass the GUID alone, with no \"/subscriptions/\" prefix and no trailing path."
  }
}

variable "description" {
  type        = string
  default     = null
  description = <<-EOT
    A description for the connection. Optional, and it updates in place.

    WORTH USING HERE MORE THAN ON MOST RESOURCES. This connection type exists to serve a retired authentication model, so a
    description recording why it still exists -- which runbook depends on it, and when that runbook is due to move to a managed
    identity -- is the difference between a deliberate exception and an asset nobody dares delete.
  EOT

  validation {
    condition     = var.description == null ? true : length(trimspace(var.description)) > 0
    error_message = "description was supplied but is empty or whitespace. Omit the argument entirely rather than passing a blank value."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-EOT
    Operation timeouts. All four operations exist on this resource.

    NOTE OBJECT-TYPE CONVERSION SILENTLY DISCARDS UNKNOWN KEYS, so a misspelled key vanishes with no error at all.

    THE PROVIDER'S DEFAULTS ARE AMPLE. A connection asset is a small stored record with no provisioning behind it.
  EOT
}

# NOTE there is deliberately no `tags` variable: azurerm_automation_connection_certificate
# exposes no tags attribute. Tag the parent Automation Account instead.
