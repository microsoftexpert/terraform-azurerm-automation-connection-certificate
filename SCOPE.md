# SCOPE — terraform-azurerm-automation-connection-certificate

## Design intent

An Azure Automation connection asset of the built-in `Azure` type: a certificate-based connection for the retired Run As
authentication model. This module owns that asset, and exists for importing and decommissioning rather than for new work.

**The resource applies cleanly while its purpose no longer exists, and that gap is the module's main subject.** Azure Automation
Run As accounts — including Classic Run As accounts — **retired on 30 September 2023** and can no longer be created or renewed
through the portal. Microsoft describes the built-in `Azure` connection type, which is exactly what this resource creates, as
*"a connection used to manage **classic** resources"* — and **Azure Service Manager retired on 31 August 2024**, with newly
created subscriptions no longer onboarding classic resource providers at all. Meanwhile
`Microsoft.Automation/automationAccounts/connections` is an ordinary ARM resource, so Terraform creates one today without
complaint.

**So this is a report rather than a refusal, and the distinction is deliberate.** This library declines to author modules for
resources that cannot be created, or that are closed to new customers. This one can be created, and an existing estate full of
these connections is better described in Terraform — visible, reviewable, deletable on purpose — than left to a portal nobody
audits. The module therefore ships aimed at import-and-decommission, states the retirement in two outputs and a leading README
warning, and directs new work to a managed identity, which removes the credential rather than protecting it better.

**This suite's secure-by-default rule cannot apply, and pretending otherwise would be dishonest.** No configuration of this
resource is the secure choice; the secure choice is a different resource. What the module can do is store no secret, validate
what is publishable, and say this plainly.

**The resource name and the connection type disagree.** There is no connection type called `Certificate`. This creates the type
`Azure`, whose stored field values are `AutomationCertificateName` and `SubscriptionID` — precisely this module's two
non-identity arguments. Anyone comparing it to the untyped `azurerm_automation_connection`, or reading a runbook that inspects a
connection's `type`, needs that mapping, so it is emitted as a string.

**And the binding to the runbooks that use it is a string resolved at execution time.** There is no dependency for Terraform to
see in either direction: renaming or deleting this connection produces no plan diff in any runbook, and a runbook can reference a
connection that was never created. The failure arrives as a job failing at some later hour.

## In scope

- `azurerm_automation_connection_certificate` — keystone `this` (single).

## Out of scope / consumed by id

- **The Automation Account** — `terraform-azurerm-automation-account`, consumed as `automation_account_name` **plus**
  `resource_group_name`, because this resource addresses its parent by name rather than by ID. Its `identity_principal_id` output
  is the **replacement** for this entire pattern.
- **The certificate asset** — `terraform-azurerm-automation-certificate`, referenced by *name*. It holds the base64 PFX and the
  private key; **no secret material passes through this module**. Its `thumbprint` attribute is what to check when
  authentication fails.
- **The untyped equivalent** — `terraform-azurerm-automation-connection` with `type = "Azure"` and `values` containing
  `AutomationCertificateName` and `SubscriptionID`. It manages the same underlying asset, so exactly one of the two should
  declare a given connection.
- **The other two typed connections** — `terraform-azurerm-automation-connection-service-principal`, whose
  `AzureServicePrincipal` type targets Azure Resource Manager and is **not** retired, and `terraform-azurerm-automation-connection-classic-certificate`,
  which is the most retired of the three. Each validates against being handed one of the others' values: this module wants a
  certificate asset **name**, the service-principal one wants a **thumbprint**.
- **The runbooks that use this connection** — `terraform-azurerm-automation-runbook`. They resolve it **by name at execution
  time**, so there is no Terraform dependency in either direction and no ordering guarantee beyond the shared parent.
- **The managed-identity replacement** — a system-assigned identity on the Automation Account plus
  `terraform-azurerm-role-assignments` to grant it what the Run As service principal held.
- **What the underlying service principal is permitted to do**, which no Azure role scopes for you and which was routinely
  subscription-wide Contributor.
- **Certificate renewal**, which is an operational schedule rather than anything Terraform expresses.
- **Classic (ASM) resources**, which the connection type targets and which no longer exist.
- **Tagging**, which has no attribute here and belongs on the Automation Account.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `name` | `string` | caller — force-new, and **a runbook interface** rather than a label |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` — force-new |
| `automation_account_name` | `string` | `terraform-azurerm-automation-account` output **`name`** — force-new |
| `automation_certificate_name` | `string` | `terraform-azurerm-automation-certificate` output **`name`** — in-place |
| `subscription_id` | `string` | caller — a **bare GUID**; resource data, not provider config; in-place |
| `description` | `string` | caller — optional, in-place; the only note that travels with the asset |
| `timeouts` | `object(...)` | caller — provider defaults are ample |

> **`subscription_id` is an exception to this suite's rule against subscription inputs, and it is justified rather than
> overlooked.** The rule exists because subscription *selection* is provider configuration. Here the provider requires it as a
> stored **field value** of the connection asset, naming where the certificate lives — one of the two properties a runbook reads
> back at execution time — and it can legitimately differ from the subscription Terraform is authenticated against. It is the
> same distinction that lets a module accept a `location` value for the resource it creates.

> **Note there is no `tags` attribute** on this resource.

## Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Create, update or delete the connection | **Contributor**, or **Automation Contributor** | the Automation Account |
| Read it | **Reader** | the connection |
| Create the certificate asset it references | **Contributor** | the Automation Account |
| **Act as the identity the certificate represents** | whatever that service principal holds | **often the whole subscription** |

> **The last row is the real exposure and no Azure role narrows it.** A Run As service principal was routinely granted
> **Contributor on the entire subscription**. This connection is what makes that identity reachable from a runbook — so
> permission to edit a runbook in this Automation Account becomes permission to act as that principal. Audit the underlying
> principal's assignments before treating this as a low-risk record.

> **Nothing in this module is a credential.** It stores a certificate asset's *name* and a subscription GUID, both identifiers.
> Microsoft notes that Automation encrypts credentials, certificates, connections and encrypted variables with an
> account-specific key held in a system-managed Key Vault, so the storage is sound — the exposure is who can execute a runbook.

## Azure Prerequisites

- **An existing Automation Account**, and its name plus resource group. Nothing here can confirm the two agree.
- **An existing Automation Certificate** in that same account, referenced by name — plus a renewal plan, since Run As
  certificates were valid for one month.
- **The subscription GUID** where that certificate lives.
- **A documented reason this is not a managed identity**, because the supported path removes the asset entirely.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; this module declares
  none of these.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The connection's Resource ID. | imports and auditing — **runbooks use the name** |
| `name` | The runbook lookup key. Force-new. | **change review** |
| `resource_group_name` / `automation_account_name` | The parent, addressed by name. Force-new. | review |
| `automation_certificate_name` | The referenced asset. In-place — this is the rotation field. | rotation |
| `subscription_id` | Where the certificate lives. In-place. Not sensitive. | review |
| `description` | Why this still exists. In-place. | review |
| `connection_type_created_is_azure_not_certificate` | The literal string `"Azure"`. | **design review** |
| `run_as_accounts_are_retired_prefer_a_managed_identity` | Always `true`. | **architecture review** |
| `the_azure_connection_type_targets_classic_resources_which_are_retired` | Always `true`. | **architecture review** |
| `stores_no_secret_only_a_reference_to_a_certificate_asset` | Always `true`. | security review |
| `runbooks_resolve_this_connection_by_name_at_execution_time` | Always `true`. | **change review** |
| `this_resource_carries_no_tags` | Always `true`. | tagging review |
| `only_the_certificate_subscription_and_description_update_in_place` | Always `true`. | change review |

> Nothing is marked sensitive, because nothing here is a secret.

## Provider gotchas

- **The resource name does not match the connection type it creates.** This is the built-in type **`Azure`**; there is no type
  called `Certificate`.
- **`subscription_id` is REQUIRED, is a bare GUID, and is resource data rather than provider configuration.**
- **The parent is addressed by name plus resource group, not by ID** — the older azurerm pattern, and two arguments that must
  agree with nothing to check them.
- **`automation_certificate_name` is a reference, not a certificate.** A connection naming an absent certificate is created
  successfully and fails when a runbook authenticates.
- **Runbooks resolve the connection by name at execution time**, so there is no dependency in either direction.
- **Force-new:** `name`, `resource_group_name`, `automation_account_name`. `automation_certificate_name`, `subscription_id` and
  `description` update in place — so certificate rotation is an in-place edit.
- **No `tags` attribute.**
- **Run As accounts retired 30 September 2023**; **ASM retired 31 August 2024**.
- **The sibling `azurerm_automation_connection_service_principal` takes a `certificate_thumbprint`**, not an asset name — the
  mix-up is plausible and is validated against here.
- **`timeouts` object-type conversion silently discards unknown keys.**
- **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `prevent_destroy`.

## Design decisions

- Per this module suite's single-primary-resource convention this is a standalone module with one resource.
- **The module ships despite a retired use case, and the triage that produced that decision is worth stating.** This suite
  refuses a resource that cannot be created or is closed to new onboarding, and ships a resource whose *scenario* is retired while
  the API remains — reporting the retirement instead. This is the second kind: the connection asset is creatable ARM, so refusing
  it would leave real estates undocumented, while recommending it would be wrong. The README leads with the warning, two outputs
  carry it, and an example builds the managed-identity replacement using none of this module.
- **`run_as_accounts_are_retired_prefer_a_managed_identity` and
  `the_azure_connection_type_targets_classic_resources_which_are_retired` are separate outputs on purpose.** The first is about
  the authentication mechanism; the second narrows it from "legacy" to "the targets no longer exist". A reader could accept the
  first and still believe the connection is useful for Resource Manager resources — it is not, and `AzureServicePrincipal` would
  be the type for that even setting retirement aside.
- **`connection_type_created_is_azure_not_certificate` is a string rather than a boolean**, because the useful fact is the value
  itself. It is the only output in this pair of modules that carries data rather than a flag, and it exists because the resource's
  name actively misleads.
- **`subscription_id` is accepted as an input and the exception is justified in three places** — the variable description, the
  README and this document. An unexplained `subscription_id` in a module in this library would read as a violation of the rule
  that auth and subscription are provider concerns, so the reasoning has to travel with it: the provider requires it as a stored
  field naming where the certificate lives, not as a deployment target.
- **A GUID is validated strictly; resource names are not.** A subscription GUID's shape is fully published and unambiguous, so a
  regex is honest there. Names are free-form, so those checks only reject the provably wrong — a Resource ID where a name belongs.
- **The thumbprint check is a probable-mistake check.** `azurerm_automation_connection_service_principal` takes a
  `certificate_thumbprint` and sits beside this resource in the documentation, so a 40-character hex value in
  `automation_certificate_name` is far more likely a mix-up than an asset genuinely named that way. Catching the plausible error
  beats catching nothing.
- **Nothing is marked sensitive, and the blast radius is documented instead.** The record holds identifiers, so redaction would
  protect nothing. What matters is that the identity behind the certificate was commonly granted subscription-wide Contributor,
  and that this connection makes it reachable from any runbook in the account — so the permissions table carries a row that is
  not a role, and an output names it.
- **`runbooks_resolve_this_connection_by_name_at_execution_time` qualifies under this suite's constant-output rule on every
  count**: consequential, invisible in state, inferable from nothing else, and producing no error in either direction. It is also
  why `name` is described as an interface rather than a label.
- **`only_the_certificate_subscription_and_description_update_in_place` is emitted for *which* three.** Certificate rotation —
  the operation this resource actually receives — is an in-place edit that leaves the runbook-facing name untouched.
- **`this_resource_carries_no_tags` is emitted rather than the variable being quietly omitted**, so a reviewer looking for the
  library's usual tagging does not go hunting for a bug.
- All argument facts, the required `subscription_id`, the force-new fields and the absent `tags` are confirmed against the pinned
  provider schema and its documentation; the built-in connection type names and their field values, the `Azure` type's classic
  scope, the Run As retirement date, the ASM retirement date, the one-month Run As certificate validity and Automation's
  encryption of secure assets are grounded in Microsoft's own Azure Automation and Azure Service Manager retirement
  documentation.
