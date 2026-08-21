# ☁️ Azure **Automation Connection (Certificate)** Terraform Module

> Manages an Azure Automation connection asset of the built-in `Azure` type — a certificate-based connection for the retired Run As authentication model. Provided to bring existing estates under Terraform, **not** for new work. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%207%20inputs-2E7D32)](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/automation_connection_certificate)
[![Caveat](https://img.shields.io/badge/Run%20As%20retired%20%E2%80%94%20use%20a%20managed%20identity-B00020)](#-read-this-first)

---

## ⚠️ Read this first

**Do not choose this module for new work.** It manages a connection asset for an authentication model Microsoft has retired:

| Fact | Date | Consequence |
|---|---|---|
| **Azure Automation Run As accounts** (including Classic Run As accounts) **retired** | **30 September 2023** | Cannot be created or renewed through the portal. This connection type is the mechanism they used. |
| **Azure Service Manager (ASM / "classic") retired** | **31 August 2024** | Microsoft describes the built-in `Azure` connection type — the one this resource creates — as *"a connection used to manage **classic** resources."* Those resources are gone, and new subscriptions do not onboard classic resource providers at all. |

**The supported replacement is a managed identity** on the Automation Account: no stored credential, no certificate, no renewal schedule, and no connection asset. Enable one, grant it the roles the Run As service principal held, and change the runbook to `Connect-AzAccount -Identity`.

**So why does this module exist?** Because the resource still works. `Microsoft.Automation/automationAccounts/connections` is an ARM resource and creating one succeeds today — so an existing estate can be imported, described, reviewed and then decommissioned deliberately rather than being left undocumented. That is a real job, and it is a different job from starting here.

> 🔒 **This suite's secure-by-default rule cannot help on this resource, and pretending otherwise would be dishonest.** No configuration of it is the secure choice — the secure choice is a different resource. The module therefore stores no secret, validates what it can, and states this in two of its outputs.

---

## 🧩 Overview

- ☁️ Creates one **`azurerm_automation_connection_certificate`** (the keystone `this`) — a connection asset of built-in type **`Azure`**.
- 🏷️ Emits `connection_type_created_is_azure_not_certificate`, because the resource name and the type it creates **do not match**.
- 🔒 Stores **no secret** — only the *name* of an Automation Certificate asset and a subscription GUID.
- ⚠️ Warns that runbooks resolve this asset **by name at execution time**, so there is no dependency Terraform can see in either direction.
- 📉 Points at managed identities in the two outputs a reviewer is most likely to read.

> 💡 **Why it matters:** this is the clearest case in the library of a resource that applies cleanly while its entire purpose has been retired. Terraform will report success, the asset will exist, and the authentication model it serves has been unavailable to create since 2023.

---

## ❤️ Support this project

If this module saves you time:

- ⭐ **Star the repository** — it helps others find it.
- 🤝 **Connect on LinkedIn:** [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  rg["terraform-azurerm-resource-group"]
  aa["terraform-azurerm-automation-account"]
  cert["terraform-azurerm-automation-certificate"]
  mod["terraform-azurerm-automation-connection-certificate"]
  untyped["terraform-azurerm-automation-connection  the untyped form, type Azure"]
  rb["terraform-azurerm-automation-runbook"]
  classic["Classic ASM resources  retired 31 August 2024"]
  mi["terraform-azurerm-user-assigned-identity  the supported replacement"]

  rg -->|"name"| aa
  aa -->|"automation_account_name"| cert
  aa -->|"automation_account_name"| mod
  cert -->|"name as automation_certificate_name"| mod
  mod -->|"resolved by NAME at execution time"| rb
  mod -.->|"equivalent to"| untyped
  rb -->|"the retired Run As pattern"| classic
  mi -->|"Connect-AzAccount -Identity instead"| rb

  classDef this fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef keystone fill:#004578,stroke:#00243c,color:#ffffff;
  classDef neutral fill:#F3F2F1,stroke:#8A8886,color:#201F1E;
  class mod this;
  class aa keystone;
  class rg,cert,untyped,rb,classic,mi neutral;
```

The Automation Account owns both the certificate and this connection; the connection points at the certificate **by name**. A runbook resolves the connection by name too, at execution time — which is why the edge into the runbook is the one Terraform cannot see. The dashed edge is the untyped equivalent, and the managed-identity path on the right is what replaces the whole chain.

---

## 🧬 What this module builds

```mermaid
flowchart TB
  subgraph inputs["Inputs"]
    n["name  the runbook lookup key, force-new"]
    rgn["resource_group_name  force-new"]
    aan["automation_account_name  force-new, by name not id"]
    cn["automation_certificate_name  a reference, in-place"]
    sid["subscription_id  a stored field value, in-place"]
    d["description  in-place"]
  end

  res["azurerm_automation_connection_certificate.this"]

  subgraph outputs["Outputs"]
    oid["id  runbooks do not use it"]
    otype["connection_type_created_is_azure_not_certificate"]
    oretired["run_as_accounts_are_retired_prefer_a_managed_identity"]
    oclassic["the_azure_connection_type_targets_classic_resources_which_are_retired"]
    osec["stores_no_secret_only_a_reference_to_a_certificate_asset"]
    oname["runbooks_resolve_this_connection_by_name_at_execution_time"]
  end

  n --> res
  rgn --> res
  aan --> res
  cn --> res
  sid --> res
  d --> res
  res --> oid
  res --> otype
  res --> oretired
  res --> oclassic
  res --> osec
  res --> oname

  classDef this fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef neutral fill:#F3F2F1,stroke:#8A8886,color:#201F1E;
  class res this;
  class n,rgn,aan,cn,sid,d,oid,otype,oretired,oclassic,osec,oname neutral;
```

| Resource | Cardinality | Purpose |
|---|---|---|
| `azurerm_automation_connection_certificate.this` | single | One connection asset of type `Azure`: a reference to a certificate, plus the subscription the certificate lives in. |

Six arguments, three force-new. Note the resource creates the built-in type `Azure` — there is no connection type called `Certificate`.

---

## ✅ Provider / Versions

| Item | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| Provider | `hashicorp/azurerm ~> 4.0` |
| Provider block | **None in this module.** The caller configures `provider "azurerm" { features {} }`, auth and subscription. |
| Module type | Standalone — one resource, no children. |

**Schema notes that bite:**

- 🔴 **The resource name does not match the connection type.** This creates the built-in type **`Azure`**, whose stored fields are `AutomationCertificateName` and `SubscriptionID`. There is no type called `Certificate`.
- 🔴 **`subscription_id` is a REQUIRED argument, and it is resource data rather than provider configuration.** It names where the *certificate* lives — one of the two field values a runbook reads back. It is a **bare GUID**, not a Resource ID.
- 🔴 **The parent is addressed by name plus resource group, not by ID** — the older azurerm pattern. Two arguments must agree and nothing here can confirm they do.
- 🔴 **`automation_certificate_name` is a reference, not a certificate.** The private key lives in an `azurerm_automation_certificate` in the same account. A connection naming an absent certificate is created successfully and fails when a runbook authenticates.
- 🔴 **Runbooks resolve the connection by name at execution time.** Renaming or deleting it produces no plan diff in any runbook, and a runbook can reference a connection that was never created.
- ⚠️ **Force-new:** `name`, `resource_group_name`, `automation_account_name`. `automation_certificate_name`, `subscription_id` and `description` update in place — so a certificate rotation is an in-place edit.
- ⚠️ **No `tags` attribute exists** on this resource.
- ⚠️ **`timeouts` object conversion silently discards unknown keys.**
- ⚠️ **`lifecycle` is not valid inside a `module` block**, so a caller cannot add `prevent_destroy`.

---

## 🔑 Required Azure RBAC Roles / Permissions

| Operation | Role | Scope |
|---|---|---|
| Create, update or delete the connection | **Contributor**, or **Automation Contributor** | the Automation Account |
| Read it | **Reader** | the connection |
| Create the certificate asset it references | **Contributor** | the Automation Account |
| **Act as the identity the certificate represents** | whatever that service principal was granted | **often the whole subscription** |

> 🔴 **The last row is the real exposure and no Azure role narrows it.** A Run As service principal was routinely granted **Contributor on the entire subscription**. This connection is what makes that identity reachable from a runbook — so permission to edit a runbook in this Automation Account becomes permission to act as that principal. Audit what the underlying identity can do before treating this as a low-risk record.

> 🔒 **Nothing in this module is sensitive**, because nothing in it is a credential — it stores a certificate asset's *name* and a subscription GUID. Microsoft notes that Automation encrypts credentials, certificates, connections and encrypted variables using an account-specific key held in a system-managed Key Vault, so the storage is sound. The exposure is the runbook, not the record.

---

## Azure Prerequisites

- **An existing Automation Account**, and its name plus resource group.
- **An existing Automation Certificate** in that same account, referenced by name — and a plan for renewing it, since Run As certificates were valid for one month.
- **The subscription GUID** where that certificate lives.
- **A reason this is not a managed identity**, documented — see *Read this first*.
- The caller configures the `provider "azurerm" { features {} }` block, auth, and subscription; this module declares none of these.

---

## 📁 Module Structure

```text
terraform-azurerm-automation-connection-certificate/
├── providers.tf     # required_version + pinned azurerm; no provider block
├── variables.tf     # 7 inputs: name, resource_group_name, automation_account_name,
│                    #           automation_certificate_name, subscription_id, description, timeouts
├── main.tf          # the keystone `this`
├── outputs.tf       # id first, then identity, then the retirement and blast-radius facts
├── README.md        # this file
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = "rg-automation-prod"
  automation_account_name     = "aa-prod"
  automation_certificate_name = "AzureRunAsCertificate"
  subscription_id             = "00000000-0000-0000-0000-000000000000"

  description                 = "Legacy Run As connection retained for runbook Invoke-NightlyReport. Retire once it moves to the account's managed identity."
}
```

> ⚠️ **`subscription_id` here is not "which subscription to deploy into".** It is a stored field of the connection naming where the certificate lives, and it is a bare GUID with no `/subscriptions/` prefix.

> 💡 **The `description` is doing real work on this resource.** It is the only place the reason for a retired-model asset travels with the asset itself.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source |
|---|---|---|
| `name` | `string` | caller — force-new, and it is a **runbook interface** |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` output `name` — force-new |
| `automation_account_name` | `string` | `terraform-azurerm-automation-account` output **`name`** — force-new |
| `automation_certificate_name` | `string` | `terraform-azurerm-automation-certificate` output **`name`** — in-place |
| `subscription_id` | `string` | caller — a bare GUID, **resource data not provider config**, in-place |
| `description` | `string` | caller — optional, in-place |
| `timeouts` | `object(...)` | caller — provider defaults are ample |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | The connection's Resource ID. | imports and auditing — **runbooks use the name, not this** |
| `name` | The runbook lookup key. Force-new. | **change review** |
| `resource_group_name` / `automation_account_name` | The parent, by name. Force-new. | review |
| `automation_certificate_name` | The referenced certificate asset. In-place. | rotation |
| `subscription_id` | Where the certificate lives. In-place. | review |
| `description` | Why this still exists. In-place. | review |
| `connection_type_created_is_azure_not_certificate` | The string `"Azure"`. | **design review** |
| `run_as_accounts_are_retired_prefer_a_managed_identity` | Always `true`. | **architecture review** |
| `the_azure_connection_type_targets_classic_resources_which_are_retired` | Always `true`. | **architecture review** |
| `stores_no_secret_only_a_reference_to_a_certificate_asset` | Always `true`. | security review |
| `runbooks_resolve_this_connection_by_name_at_execution_time` | Always `true`. | **change review** |
| `this_resource_carries_no_tags` | Always `true`. | tagging review |
| `only_the_certificate_subscription_and_description_update_in_place` | Always `true`. | change review |

---

## 📚 Example Library

<details><summary><strong>1 · Minimal call</strong></summary>

```hcl
module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = "rg-automation-prod"
  automation_account_name     = "aa-prod"
  automation_certificate_name = "AzureRunAsCertificate"
  subscription_id             = "00000000-0000-0000-0000-000000000000"
}
```

> ℹ️ **`AzureRunAsConnection` is the name most runbooks expect**, because it is what the retired Run As feature created automatically. Reusing it keeps an existing runbook working — and is a good indicator that runbook should be migrated.

</details>

<details><summary><strong>2 · The managed-identity alternative — what to build instead</strong></summary>

```hcl
# The Automation Account already has a system-assigned identity when created with one.
module "automation_account" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-account.git?ref=v1.0.0"

  name                = "aa-prod"
  resource_group_name = module.rg.name
  location            = "eastus2"
}

# Grant that identity what the Run As service principal held — scoped as tightly as the
# runbook actually needs, rather than the subscription-wide Contributor it usually had.
module "automation_identity_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-role-assignments.git?ref=v1.0.0"

  scope = module.rg.id

  role_assignments = {
    automation_runbook = {
      principal_id         = module.automation_account.identity_principal_id
      role_definition_name = "Contributor"
      principal_type       = "ServicePrincipal"
    }
  }
}
```

Then in the runbook:

```powershell
# Replaces Get-AutomationConnection plus Connect-AzAccount -ServicePrincipal
Connect-AzAccount -Identity
```

> 💡 **This removes the certificate, the renewal schedule and the connection asset together** — and the migration is a good moment to narrow the scope, since Run As principals were commonly given Contributor across the whole subscription.

> ℹ️ **No resource from this module appears above**, deliberately. This is the example that argues you do not need it.

</details>

<details><summary><strong>3 · Paired with the certificate it references</strong></summary>

```hcl
variable "run_as_certificate_base64" {
  description = "Base64-encoded PFX. Provision out of band; never commit it."
  type        = string
  sensitive   = true
}

module "run_as_certificate" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-certificate.git?ref=v1.0.0"

  name                    = "AzureRunAsCertificate"
  resource_group_name     = module.rg.name
  automation_account_name = module.automation_account.name
  base64                  = var.run_as_certificate_base64
}

module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = module.rg.name
  automation_account_name     = module.automation_account.name
  automation_certificate_name = module.run_as_certificate.name
  subscription_id             = "00000000-0000-0000-0000-000000000000"
}
```

> 🔒 **The certificate module takes the secret; this one does not.** Wiring `module.run_as_certificate.name` also gives Terraform a real dependency edge, so the certificate is created first — which matters, because a connection naming an absent certificate applies cleanly and fails at runbook execution.

> ⚠️ **Provision the PFX out of band and pass a reference.** Note `sensitive = true` redacts plan output; it does not encrypt state, so the backend must be encrypted and access-controlled.

</details>

<details><summary><strong>4 · Rotating the certificate is an in-place edit</strong></summary>

```hcl
module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = "rg-automation-prod"
  automation_account_name     = "aa-prod"

  # Repointed at a renewed asset. In-place: the name runbooks depend on is untouched.
  automation_certificate_name = "AzureRunAsCertificate-2026"
  subscription_id             = "00000000-0000-0000-0000-000000000000"
}

output "what_can_change_safely" {
  value = module.run_as_connection.only_the_certificate_subscription_and_description_update_in_place
}
```

> 💡 **This is the operation the resource is most often subjected to, and it is the safe one.** Microsoft cited monthly certificate renewal as a reason to move to managed identities — which have nothing to rotate.

</details>

<details><summary><strong>5 · The type it creates is <code>Azure</code>, not <code>Certificate</code></strong></summary>

```hcl
output "actual_connection_type" {
  # Always the string "Azure".
  value = module.run_as_connection.connection_type_created_is_azure_not_certificate
}
```

The untyped equivalent, which makes the mapping explicit:

```hcl
module "run_as_connection_untyped" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection.git?ref=v1.0.0"

  name                    = "AzureRunAsConnection"
  resource_group_name     = "rg-automation-prod"
  automation_account_name = "aa-prod"

  type = "Azure"

  values = {
    AutomationCertificateName = "AzureRunAsCertificate"
    SubscriptionID            = "00000000-0000-0000-0000-000000000000"
  }
}
```

> ⚠️ **There is no connection type called `Certificate`.** The resource name describes the credential it points at; the type name describes what the connection is for. A runbook inspecting a connection's type sees `Azure`.

> ℹ️ **Pick one form, not both** — they manage the same underlying asset, so two configurations naming the same connection will fight over it.

</details>

<details><summary><strong>6 · What the <code>subscription_id</code> validation rejects</strong></summary>

```hcl
# Rejected — a Resource ID. This argument is a bare GUID.
subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"

# Rejected — not a GUID at all.
subscription_id = "not-a-guid"

# Accepted.
subscription_id = "00000000-0000-0000-0000-000000000000"
```

> ℹ️ **A GUID is one of the few shapes worth enforcing strictly**, because it is fully published and unambiguous — unlike a resource name, where a closed check would risk refusing legal input.

</details>

<details><summary><strong>7 · What the certificate-name validation rejects</strong></summary>

```hcl
# Rejected — a 40-character SHA-1 thumbprint. That is what the SERVICE PRINCIPAL
# connection type takes; this one takes an asset name.
automation_certificate_name = "A1B2C3D4E5F60718293A4B5C6D7E8F9012345678"

# Rejected — a Resource ID.
automation_certificate_name = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg"

# Accepted.
automation_certificate_name = "AzureRunAsCertificate"
```

> 💡 **The thumbprint check exists because the confusion is real.** `azurerm_automation_connection_service_principal` takes a `certificate_thumbprint`, and the two resources sit next to each other in the docs. Catching the plausible mix-up beats catching nothing.

</details>

<details><summary><strong>8 · Why <code>subscription_id</code> is a variable here at all</strong></summary>

```hcl
module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = "rg-automation-prod"
  automation_account_name     = "aa-prod"
  automation_certificate_name = "AzureRunAsCertificate"

  # NOT "which subscription to deploy into" — that is the caller's provider block.
  # This is a stored FIELD VALUE of the connection asset, naming where the
  # certificate lives, and a runbook reads it back at execution time.
  subscription_id             = "00000000-0000-0000-0000-000000000000"
}
```

> ℹ️ **This library does not otherwise accept a `subscription_id` input**, because subscription selection is provider configuration. The exception here is the same distinction that lets a module accept a `location` *value* for the resource it creates: the provider requires this as resource data, and it can legitimately differ from the subscription Terraform is authenticated against.

</details>

<details><summary><strong>9 · The runbook dependency Terraform cannot see</strong></summary>

```hcl
module "nightly_report" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-runbook.git?ref=v1.0.0"

  name                    = "Invoke-NightlyReport"
  resource_group_name     = "rg-automation-prod"
  location                = "eastus2"
  automation_account_name = "aa-prod"
  runbook_type            = "PowerShell"
}

output "why_the_name_must_not_change" {
  value = module.run_as_connection.runbooks_resolve_this_connection_by_name_at_execution_time
}
```

Inside the runbook, the only thing linking the two:

```powershell
$connection = Get-AutomationConnection -Name "AzureRunAsConnection"
```

> ⚠️ **There is no dependency edge in either direction.** Renaming or deleting the connection produces no plan diff in the runbook, no warning and no error — the failure arrives as a job failing at some later hour, possibly on a schedule nobody watches. Equally, a runbook can reference a connection that never existed and Terraform will never mention it.

> 💡 **Keep `name` stable and record the pairing in `description`**, since that is the one note that travels with the asset.

</details>

<details><summary><strong>10 · Importing an existing connection — the main legitimate use</strong></summary>

```hcl
module "existing_run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = "rg-automation-legacy"
  automation_account_name     = "aa-legacy"
  automation_certificate_name = "AzureRunAsCertificate"
  subscription_id             = "00000000-0000-0000-0000-000000000000"

  description                 = "Imported 2026-07. Owner: platform-ops. Migration to managed identity tracked in OPS-1421."
}
```

```bash
terraform import 'module.existing_run_as_connection.azurerm_automation_connection_certificate.this' \
  "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-automation-legacy/providers/Microsoft.Automation/automationAccounts/aa-legacy/connections/AzureRunAsConnection"
```

> 💡 **This is what the module is for.** Bringing a retired-model asset under Terraform makes it visible, reviewable and deletable on purpose — which is strictly better than leaving it undocumented because no supported way to declare it exists.

> ⚠️ **Import does not make it supported.** Record the migration owner and ticket in `description` at the same time, or the import becomes the reason nobody revisits it.

</details>

<details><summary><strong>11 · Several connections across accounts with <code>for_each</code></strong></summary>

```hcl
variable "legacy_connections" {
  type = map(object({
    resource_group_name         = string
    automation_account_name     = string
    automation_certificate_name = string
    subscription_id             = string
  }))
  default = {}
}

module "legacy_run_as" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"
  for_each                    = var.legacy_connections

  name                        = "AzureRunAsConnection"
  resource_group_name         = each.value.resource_group_name
  automation_account_name     = each.value.automation_account_name
  automation_certificate_name = each.value.automation_certificate_name
  subscription_id             = each.value.subscription_id

  description                 = "Legacy Run As connection in ${each.key}. Pending migration to a managed identity."
}

output "legacy_inventory" {
  description = "What is left to migrate."
  value       = { for key, mod in module.legacy_run_as : key => mod.id }
}
```

> 💡 **An empty default is the right one here.** The map exists to inventory what already exists, so a fresh composition starts with nothing and the output doubles as a migration backlog.

</details>

<details><summary><strong>12 · The blast radius nothing in Azure scopes for you</strong></summary>

```hcl
output "security_review_facts" {
  value = {
    module_holds_no_secret = module.run_as_connection.stores_no_secret_only_a_reference_to_a_certificate_asset
    run_as_is_retired      = module.run_as_connection.run_as_accounts_are_retired_prefer_a_managed_identity
    type_targets_classic   = module.run_as_connection.the_azure_connection_type_targets_classic_resources_which_are_retired
  }
}
```

> 🔴 **A Run As service principal was routinely granted Contributor on the whole subscription.** This connection makes that identity reachable from any runbook in the account — so permission to edit a runbook here is permission to act as that principal, and no Azure role narrows it. Audit the underlying principal's assignments before treating this record as low-risk.

> 🔒 **The record itself is not a credential**, and Automation encrypts connections, certificates and credentials with an account-specific key in a system-managed Key Vault. The storage is sound; the exposure is who can execute a runbook.

</details>

<details><summary><strong>13 · 🏗️ End-to-end composition — the legacy asset alongside its replacement</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

variable "run_as_certificate_base64" {
  description = "Base64-encoded PFX. Provision out of band; never commit it."
  type        = string
  sensitive   = true
}

module "rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-automation-prod"
  location = "eastus2"

  tags = { environment = "prod" }
}

# 1 · The Automation Account. Tag here; the connection has no tags.
module "automation_account" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-account.git?ref=v1.0.0"

  name                = "aa-prod"
  resource_group_name = module.rg.name
  location            = "eastus2"

  tags = { environment = "prod" }
}

# 2 · The certificate asset. This is where the secret lives.
module "run_as_certificate" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-certificate.git?ref=v1.0.0"

  name                    = "AzureRunAsCertificate"
  resource_group_name     = module.rg.name
  automation_account_name = module.automation_account.name
  base64                  = var.run_as_certificate_base64
}

# 3 · This module. The legacy connection, retained deliberately and documented.
module "run_as_connection" {
  source                      = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-connection-certificate.git?ref=v1.0.0"

  name                        = "AzureRunAsConnection"
  resource_group_name         = module.rg.name
  automation_account_name     = module.automation_account.name
  automation_certificate_name = module.run_as_certificate.name
  subscription_id             = "00000000-0000-0000-0000-000000000000"

  description                 = "Retained for Invoke-NightlyReport only. Migration to the account's managed identity tracked in OPS-1421."
}

# 4 · The replacement, built alongside so the runbook can be cut over and this
#     whole branch deleted. Scoped to the resource group, not the subscription.
module "automation_identity_access" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-role-assignments.git?ref=v1.0.0"

  scope = module.rg.id

  role_assignments = {
    automation_runbook = {
      principal_id         = module.automation_account.identity_principal_id
      role_definition_name = "Contributor"
      principal_type       = "ServicePrincipal"
    }
  }
}

# 5 · The runbook. Note nothing here references the connection — that link is a
#     string inside the runbook's own code.
module "nightly_report" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-automation-runbook.git?ref=v1.0.0"

  name                    = "Invoke-NightlyReport"
  resource_group_name     = module.rg.name
  location                = "eastus2"
  automation_account_name = module.automation_account.name
  runbook_type            = "PowerShell"
}

output "migration_backlog" {
  description = "The legacy connection to remove once the runbook uses Connect-AzAccount -Identity."
  value = {
    connection_id   = module.run_as_connection.id
    connection_name = module.run_as_connection.name
    replacement     = module.automation_account.identity_principal_id
  }
}
```

> ⚠️ **Step 5 depends on step 3 and Terraform cannot tell.** The runbook resolves `AzureRunAsConnection` by name when it executes, so there is no edge, no ordering guarantee expressed here beyond what the account provides, and no warning if the connection is removed first.

> 💡 **Steps 3 and 4 exist side by side on purpose.** That is what a migration looks like: the legacy asset documented with an owner and a ticket, the replacement identity already granted, and a single change inside the runbook to switch over — after which steps 2 and 3 are deleted together.

</details>

---

## 📥 Inputs

| Input | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — | **Required.** Force-new. A **runbook interface**, not a label. |
| `resource_group_name` | `string` | — | **Required.** Force-new. |
| `automation_account_name` | `string` | — | **Required.** Force-new. By name, not ID. |
| `automation_certificate_name` | `string` | — | **Required.** In-place. A reference, not a certificate. |
| `subscription_id` | `string` | — | **Required.** In-place. A **bare GUID**; resource data, not provider config. |
| `description` | `string` | `null` | In-place. Record why this still exists. |
| `timeouts` | `object(...)` | `null` | All four operations. Unknown keys are discarded silently. |

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "name" { type = string }

variable "resource_group_name" { type = string }

variable "automation_account_name" { type = string }

# Rejects a 40-char SHA-1 thumbprint (that is the service-principal type's argument).
variable "automation_certificate_name" { type = string }

# A bare GUID. Rejects a "/subscriptions/..." Resource ID.
variable "subscription_id" { type = string }

variable "description" {
  type    = string
  default = null
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

> ℹ️ **There is no `tags` variable**, because the resource has no `tags` attribute.

</details>

---

## 🧾 Outputs

| Output | Type | Notes |
|---|---|---|
| `id` | `string` | The Resource ID. Runbooks use the name instead. |
| `name` | `string` | The runbook lookup key. Force-new. |
| `resource_group_name` | `string` | Force-new. |
| `automation_account_name` | `string` | Force-new. |
| `automation_certificate_name` | `string` | In-place. |
| `subscription_id` | `string` | In-place. Not sensitive — an identifier, not a secret. |
| `description` | `string` | In-place, or `null`. |
| `connection_type_created_is_azure_not_certificate` | `string` | The literal `"Azure"`. |
| `run_as_accounts_are_retired_prefer_a_managed_identity` | `bool` | Always `true`. **Read this one.** |
| `the_azure_connection_type_targets_classic_resources_which_are_retired` | `bool` | Always `true`. |
| `stores_no_secret_only_a_reference_to_a_certificate_asset` | `bool` | Always `true`. |
| `runbooks_resolve_this_connection_by_name_at_execution_time` | `bool` | Always `true`. |
| `this_resource_carries_no_tags` | `bool` | Always `true`. |
| `only_the_certificate_subscription_and_description_update_in_place` | `bool` | Always `true`. |

> 🔒 **Nothing is marked sensitive, and nothing needs to be.** The module stores a certificate asset's name and a subscription GUID — both identifiers.

---

## 🧠 Architecture Notes

**This resource applies cleanly while its purpose no longer exists, and that gap is the module's main subject.** Run As accounts retired on 30 September 2023 and can no longer be created or renewed; the built-in `Azure` connection type this resource creates is described by Microsoft as being for managing **classic** resources, and ASM retired on 31 August 2024. Meanwhile `Microsoft.Automation/automationAccounts/connections` is an ordinary ARM resource, so Terraform will create one today without complaint. That combination — a working API behind a retired purpose — is why two of the outputs exist and why the README leads with a warning rather than a feature list.

**It is not a refusal, and the distinction is deliberate.** This library declines to author modules for resources that cannot be created at all, or that are closed to new customers. This one can be created, and an existing estate full of these connections is better described in Terraform than left to a portal nobody audits. So the module ships, aimed squarely at import-and-decommission rather than greenfield use, and says which is which.

**The resource name and the connection type disagree.** There is no connection type called `Certificate`; this creates the type `Azure`, whose stored field values are `AutomationCertificateName` and `SubscriptionID` — exactly this module's two non-identity arguments. Anyone comparing it to the untyped `azurerm_automation_connection`, or reading a runbook that inspects a connection's `type`, needs that mapping, so it is emitted as a string output rather than buried in prose.

**`subscription_id` is a module variable, and this library's rules say it should not be.** The rule exists because subscription selection is provider configuration; the exception here is that the provider requires it as *resource data* — a stored field naming where the certificate lives, read back by a runbook at execution time, and legitimately different from the subscription Terraform is authenticated against. It is the same distinction that lets a module accept a `location` value for the resource it creates. Stating the exception explicitly is the point: an unexplained `subscription_id` in a module would otherwise read as a rule violation.

**Nothing here is a secret, and the thing it points at is.** The connection stores a certificate asset's *name*; the private key lives in an `azurerm_automation_certificate`, and Automation encrypts that with an account-specific key in a system-managed Key Vault. So the module marks nothing sensitive. The exposure is elsewhere and larger than the record suggests: a Run As service principal was commonly granted Contributor across the whole subscription, and this connection is what makes that identity usable from any runbook in the account. Permission to edit a runbook becomes permission to act as that principal, and no Azure role scopes that more finely.

**The binding between this asset and the runbooks that use it is a string, resolved at execution time.** There is no dependency for Terraform to see in either direction: renaming or deleting the connection produces no plan diff in any runbook, and a runbook can reference a connection that was never created. The practical consequences are to treat `name` as an interface and to record the pairing in `description`, which is the only note that travels with the asset.

**The force-new split favours the operation people actually perform.** A certificate rotation changes `automation_certificate_name` in place and leaves `name` — the part runbooks depend on — untouched. The three force-new arguments are all identity.

---

## 🧱 Design Principles

| Concern | This module's position | Why |
|---|---|---|
| A retired authentication model | **Ships, and says so twice in the outputs plus a leading README warning.** | The resource is creatable, so refusing it would leave real estates undocumented; recommending it would be wrong. |
| New work | **Directed to a managed identity**, with an example that uses none of this module. | The replacement removes the credential rather than protecting it better. |
| Secure-by-default | **Declared inapplicable, explicitly.** | No configuration of this resource is the secure one; the secure choice is a different resource. |
| Secrets | **None accepted, none emitted, nothing marked sensitive.** | It stores a certificate's name and a GUID — both identifiers. |
| The real blast radius | **Named in the permissions table and an output.** | No Azure role scopes what the underlying principal can do, and it was usually subscription-wide Contributor. |
| `subscription_id` as an input | **Accepted, with the exception justified in the description, the README and SCOPE.** | The provider requires it as resource data; an unexplained one would read as a rule violation. |
| A GUID | **Strictly validated.** | Fully published and unambiguous — unlike a resource name, where a closed check risks refusing legal input. |
| A thumbprint where a name belongs | **Rejected.** | The sibling service-principal type takes a thumbprint; the mix-up is plausible and catchable. |
| The invisible runbook dependency | Named in an output. | It produces no plan diff and no error in either direction. |
| `tags` | **Absent, and the absence is stated.** | The schema has no `tags`; tag the Automation Account. |

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module with `?ref=v1.0.0` — never a branch. Plan-only; a human applies from CI.

**Before adding one of these, check whether you need it:**

```bash
# Does the Automation Account already have a managed identity? If so, prefer it.
az automation account show \
  --name "aa-prod" --resource-group "rg-automation-prod" \
  --query "identity"

# Which runbooks still call Get-AutomationConnection? Those are the migration backlog.
az automation runbook list \
  --automation-account-name "aa-prod" --resource-group "rg-automation-prod" \
  --query "[].name"
```

---

## 🧪 Testing

**What the offline gate proves:** that the configuration parses against the pinned provider, that formatting is canonical, and — via `terraform console` with variables files — that every `validation {}` fires on the input it targets. Proved with a failing value each: a Resource ID in `name`, `resource_group_name`, `automation_account_name` and `automation_certificate_name`; an empty string in each of those four; a 40-character SHA-1 thumbprint in `automation_certificate_name`; a `/subscriptions/`-prefixed value and a non-GUID in `subscription_id`; and a blank `description`. Proved as accepted: a complete, realistic call with a described purpose.

**What only an apply exercises:** whether the Automation Account exists in that resource group, whether the named certificate asset exists in it, and whether the caller holds Contributor.

**What no Terraform run exercises at all:** whether any runbook resolves this connection by name, whether the referenced certificate has expired, and what the underlying service principal is permitted to do. All three are the things most likely to be wrong.

---

## 💬 Example Output

```text
Outputs:

automation_account_name = "aa-prod"
automation_certificate_name = "AzureRunAsCertificate"
connection_type_created_is_azure_not_certificate = "Azure"
description = "Retained for Invoke-NightlyReport only. Migration to the account's managed identity tracked in OPS-1421."
id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-automation-prod/providers/Microsoft.Automation/automationAccounts/aa-prod/connections/AzureRunAsConnection"
name = "AzureRunAsConnection"
only_the_certificate_subscription_and_description_update_in_place = true
resource_group_name = "rg-automation-prod"
run_as_accounts_are_retired_prefer_a_managed_identity = true
runbooks_resolve_this_connection_by_name_at_execution_time = true
stores_no_secret_only_a_reference_to_a_certificate_asset = true
subscription_id = "00000000-0000-0000-0000-000000000000"
the_azure_connection_type_targets_classic_resources_which_are_retired = true
this_resource_carries_no_tags = true
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `subscription_id must be a bare subscription GUID` | A `/subscriptions/...` Resource ID was passed. | Pass the GUID alone. |
| `automation_certificate_name looks like a 40-character SHA-1 certificate THUMBPRINT` | The service-principal type's argument was used here. | Pass the Automation Certificate's asset name. |
| `looks like a Resource ID` on a name argument | An ID where a name belongs. | This resource addresses its parent by name plus resource group. |
| Apply fails: Automation Account not found | The name and resource group do not agree. | Wire both from `terraform-azurerm-automation-account`. |
| Apply succeeds, runbook authentication fails | The referenced certificate asset does not exist, or has expired. | Create it with `terraform-azurerm-automation-certificate`; check its `thumbprint`. |
| Runbook fails after a config change | `name` changed — runbooks resolve it by name at execution time. | Restore the name, or update every runbook that references it. |
| Runbook cannot manage classic resources | ASM retired 31 August 2024. | There is nothing to fix; the target no longer exists. |
| Cannot create a Run As account in the portal | Retired 30 September 2023. | Use a managed identity; see example 2. |
| Two configurations fight over one connection | Both the typed and untyped forms name it. | Keep one; they manage the same asset. |
| No `tags` argument accepted | The resource has no `tags` attribute. | Tag the Automation Account. |
| Plan replaces the connection unexpectedly | `name`, `resource_group_name` or `automation_account_name` changed — all force-new. | Only the certificate, subscription and description update in place. |

---

## 🔗 Related Docs

- [`azurerm_automation_connection_certificate` provider reference](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/automation_connection_certificate)
- [Microsoft Learn — Manage connections in Azure Automation](https://learn.microsoft.com/azure/automation/automation-connections)
- [Microsoft Learn — Migrate from a Run As account to managed identities](https://learn.microsoft.com/azure/automation/migrate-run-as-accounts-managed-identity)
- [Microsoft Learn — Azure Service Manager retirement](https://learn.microsoft.com/azure/azure-resource-manager/management/asm-retirement)
- [Microsoft Learn — Use a system-assigned managed identity for an Automation account](https://learn.microsoft.com/azure/automation/enable-managed-identity-for-automation)
- Parent: **`terraform-azurerm-automation-account`** — supplies `automation_account_name`, and its `identity_principal_id` is the replacement for this whole pattern.
- Sibling: **`terraform-azurerm-automation-certificate`** — holds the certificate this connection references, and the secret this module never sees.
- Sibling: **`terraform-azurerm-automation-connection`** — the untyped form; `type = "Azure"` with `values` is equivalent to this module.
- Sibling: **`terraform-azurerm-automation-connection-service-principal`** — the `AzureServicePrincipal` type. **Not retired**, targets Azure Resource Manager, and the right choice where a managed identity cannot reach the target. Note it takes a certificate **thumbprint** where this module takes an asset **name**.
- Sibling: **`terraform-azurerm-automation-connection-classic-certificate`** — the `AzureClassicCertificate` type, and the most retired of the three.
- Sibling: **`terraform-azurerm-automation-runbook`** — resolves this connection by name at execution time.
- Sibling: **`terraform-azurerm-role-assignments`** — grants the managed identity what the Run As principal held.
- Sibling: **`terraform-azurerm-user-assigned-identity`** — the other managed-identity route. Example 2 uses the Automation Account's *system-assigned* identity, which needs no extra resource; a user-assigned identity is preferable when several accounts or runbooks should share one principal.
- This module's [`SCOPE.md`](./SCOPE.md).

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
