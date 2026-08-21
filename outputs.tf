output "id" {
  value       = azurerm_automation_connection_certificate.this.id
  description = <<-EOT
    The Automation Connection's Resource ID.

    NOTE RUNBOOKS DO NOT USE IT. They resolve the connection by NAME at execution time, so this ID is for imports and auditing
    rather than for wiring anything together.
  EOT
}

output "name" {
  value       = azurerm_automation_connection_certificate.this.name
  description = <<-EOT
    The connection's name -- the string a runbook passes to `Get-AutomationConnection`. Force-new.

    TREAT IT AS AN INTERFACE. Renaming replaces the connection and breaks every runbook that referenced the old name, with no
    plan-time or apply-time signal at all, because the lookup happens when the runbook runs.
  EOT
}

output "resource_group_name" {
  value       = azurerm_automation_connection_certificate.this.resource_group_name
  description = "The resource group holding the Automation Account. Force-new."
}

output "automation_account_name" {
  value       = azurerm_automation_connection_certificate.this.automation_account_name
  description = "The parent Automation Account's name. Force-new. Note the parent is addressed by name plus resource group rather than by ID."
}

output "automation_certificate_name" {
  value       = azurerm_automation_connection_certificate.this.automation_certificate_name
  description = <<-EOT
    The name of the Automation Certificate asset this connection points at. Updates in place.

    A REFERENCE, NOT A CERTIFICATE -- pair it with an `azurerm_automation_certificate` in the same account, whose `thumbprint`
    attribute is the thing to check when authentication fails.
  EOT
}

output "subscription_id" {
  value       = azurerm_automation_connection_certificate.this.subscription_id
  description = <<-EOT
    The subscription where the certificate exists, as a bare GUID. Updates in place.

    NOT SENSITIVE, AND NOT PROVIDER CONFIGURATION. A subscription ID is an identifier rather than a secret, and this one is a
    stored field of the connection asset rather than a statement about where Terraform is deploying.
  EOT
}

output "description" {
  value       = azurerm_automation_connection_certificate.this.description
  description = "The connection's description, or `null`. Updates in place, and the best place to record why a retired-model connection still exists."
}

output "connection_type_created_is_azure_not_certificate" {
  value       = "Azure"
  description = <<-EOT
    The built-in Automation connection **type** this resource creates: the string `Azure`.

    THE RESOURCE NAME AND THE TYPE NAME DO NOT MATCH, which is the single most confusing thing about this resource. It is called
    `..._connection_certificate`, and there is no connection type called `Certificate` -- what it creates is the built-in type
    `Azure`, whose stored field values are `AutomationCertificateName` and `SubscriptionID`. Those are exactly this module's two
    non-identity arguments.

    SO THE EQUIVALENT UNTYPED CALL IS `terraform-azurerm-automation-connection` with `type = "Azure"` and those two keys in its
    `values` map. This module is the typed convenience form of that; anyone comparing the two, or reading a runbook that
    inspects a connection's type, needs the mapping.
  EOT
}

output "run_as_accounts_are_retired_prefer_a_managed_identity" {
  value       = true
  description = <<-EOT
    Always `true`, and it is the most important thing this module emits.

    AZURE AUTOMATION RUN AS ACCOUNTS -- INCLUDING CLASSIC RUN AS ACCOUNTS -- RETIRED ON 30 SEPTEMBER 2023, and Microsoft states
    they can no longer be created or renewed through the portal. Certificate-based connection assets like this one are the
    mechanism those accounts used: a runbook read the connection, pulled a certificate thumbprint or asset name out of it, and
    called `Connect-AzAccount -ServicePrincipal`. The replacement is a **managed identity** on the Automation Account -- system-
    or user-assigned -- which authenticates with no stored credential, no connection asset and nothing to rotate.

    THE RESOURCE STILL WORKS, WHICH IS WHY THIS MODULE EXISTS. `Microsoft.Automation/automationAccounts/connections` is an ARM
    resource and creating one succeeds today, so an existing estate can be brought under Terraform, imported, documented and
    then decommissioned deliberately. That is a legitimate use, and it is a different thing from choosing this for new work.

    FOR NEW WORK, DO NOT USE THIS MODULE. Enable a managed identity on the Automation Account, grant it the roles the Run As
    service principal held, and change the runbook to `Connect-AzAccount -Identity`. That removes the certificate, the renewal
    schedule and this resource together.

    THIS SUITE'S SECURE-BY-DEFAULT RULE CANNOT HELP HERE, and the honest statement is that no configuration of this resource is
    the secure choice -- the secure choice is a different resource entirely. So the module validates what it can, stores no
    secret, and says this.
  EOT
}

output "the_azure_connection_type_targets_classic_resources_which_are_retired" {
  value       = true
  description = <<-EOT
    Always `true`, and it narrows the point above from "legacy" to "retired".

    MICROSOFT'S OWN DESCRIPTION OF THE BUILT-IN `Azure` CONNECTION TYPE is a connection "used to manage **classic**
    resources" -- the Azure Service Manager deployment model. **ASM reached retirement on 31 August 2024**, classic resource
    providers were retired with it, and newly created subscriptions do not onboard `Microsoft.ClassicCompute` at all.

    SO THE CANONICAL PURPOSE OF THIS CONNECTION TYPE NO LONGER EXISTS. A runbook using it to manage classic resources has
    nothing left to manage, and on a new subscription could not reach them even in principle.

    WHAT REMAINS LEGITIMATE IS NARROW AND WORTH NAMING: importing and documenting connections that already exist, and custom
    runbooks that read this asset's two stored fields for their own purposes rather than for classic resource management --
    since `Get-AutomationConnection` returns whatever is stored regardless of what the type was intended for.

    IF THE GOAL IS RESOURCE MANAGER RESOURCES, THIS IS THE WRONG TYPE EVEN SETTING RETIREMENT ASIDE. `AzureServicePrincipal` --
    the resource `azurerm_automation_connection_service_principal`, wrapped by this suite's
    `terraform-azurerm-automation-connection-service-principal` -- is the Resource Manager equivalent, and a managed identity is
    better than either.
  EOT
}

output "stores_no_secret_only_a_reference_to_a_certificate_asset" {
  value       = true
  description = <<-EOT
    Always `true`, and it is the one genuinely reassuring fact about this resource.

    NO SECRET MATERIAL PASSES THROUGH THIS MODULE. The connection stores the certificate asset's NAME and a subscription GUID --
    both identifiers, neither a credential. The private key lives in an `azurerm_automation_certificate`, so nothing here is
    marked `sensitive` because nothing here is sensitive.

    BUT THE ASSET IT POINTS AT IS A CREDENTIAL, and this connection is what makes it reachable. Microsoft notes that Automation
    encrypts credentials, certificates, connections and encrypted variables with an account-specific key held in a
    system-managed Key Vault -- so the storage is sound, and the exposure is the runbook: anything that can execute in this
    Automation Account can read this connection and authenticate as whatever the certificate represents.

    WHICH IS THE REAL BLAST RADIUS, and no Azure role scopes it more finely. A Run As service principal was routinely granted
    **Contributor on the whole subscription**, so permission to edit a runbook became permission to act as that principal.
    Check what the underlying identity can do before treating this as a low-risk record.
  EOT
}

output "runbooks_resolve_this_connection_by_name_at_execution_time" {
  value       = true
  description = <<-EOT
    Always `true`. The binding between a runbook and this asset is a string looked up when the runbook runs.

    SO THERE IS NO DEPENDENCY FOR TERRAFORM TO SEE, IN EITHER DIRECTION. Renaming or deleting this connection produces no plan
    diff in any runbook, no warning and no error -- the failure surfaces as a runbook job failing at some later hour, quite
    possibly on a schedule nobody is watching. Equally, a runbook can reference a connection that was never created, and
    Terraform will never mention it.

    THE PRACTICAL CONSEQUENCE: keep `name` stable, and record the dependency somewhere a human reads -- the `description`
    argument is the obvious place, since it travels with the asset.
  EOT
}

output "this_resource_carries_no_tags" {
  value       = true
  description = <<-EOT
    Always `true`. `azurerm_automation_connection_certificate` exposes no `tags` attribute, so this module has no `tags`
    variable.

    A SCHEMA OMISSION RATHER THAN A MODULE ONE, stated so a reviewer looking for the library's usual tagging does not go hunting
    for a bug. Tag the parent Automation Account; this record costs nothing and allocates to nothing.
  EOT
}

output "only_the_certificate_subscription_and_description_update_in_place" {
  value       = true
  description = <<-EOT
    Always `true`. `automation_certificate_name`, `subscription_id` and `description` update in place; `name`,
    `resource_group_name` and `automation_account_name` are force-new.

    WHICH MEANS A CERTIFICATE ROTATION IS AN IN-PLACE EDIT. Pointing the connection at a renewed certificate asset changes one
    field and leaves the name -- the part runbooks depend on -- untouched. That is the operation this resource is most often
    subjected to, and it is the safe one.
  EOT
}
