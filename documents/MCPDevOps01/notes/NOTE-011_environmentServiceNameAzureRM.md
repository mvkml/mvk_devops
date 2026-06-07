# NOTE-011 — environmentServiceNameAzureRM: 'azure-sc-terraform'
**Date:** 2026-06-08  
**Context:** TerraformTaskV4@4 — role of the Azure service connection input

---

## The Input

```yaml
- task: TerraformTaskV4@4
  inputs:
    ...
    environmentServiceNameAzureRM: 'azure-sc-terraform'
```

---

## What It Is

`environmentServiceNameAzureRM` points to an **Azure DevOps Service Connection** named
`azure-sc-terraform`.

A Service Connection is a saved, secure link between Azure DevOps and an Azure subscription.
It stores the Service Principal credentials (Client ID, Client Secret, Tenant ID,
Subscription ID) inside Azure DevOps — not in any file or variable.

**Where to find it:**  
Azure DevOps → Project Settings → Service connections → `azure-sc-terraform`

---

## What the Task Does With It

When `TerraformTaskV4@4` runs with this input, it:

1. Reads the Service Connection credentials from Azure DevOps internally
2. Sets these **environment variables** on the agent for the duration of the task:

```
ARM_CLIENT_ID       = <from service connection>
ARM_CLIENT_SECRET   = <from service connection>
ARM_TENANT_ID       = <from service connection>
ARM_SUBSCRIPTION_ID = <from service connection>
```

3. The Terraform `azurerm` provider automatically reads `ARM_*` environment variables
   if no explicit credentials are set in the provider block

---

## Two Authentication Paths — Why Both Exist

In this pipeline, credentials appear in **two places**:

```yaml
# Path 1 — via environmentServiceNameAzureRM (sets ARM_* env vars)
environmentServiceNameAzureRM: 'azure-sc-terraform'

# Path 2 — via -var flags (passed as Terraform input variables)
commandOptions: >
  -var="client_id=$(ARM_CLIENT_ID)"
  -var="client_secret=$(ARM_CLIENT_SECRET)"
  ...
```

| Path | What it feeds | Used by |
|------|--------------|---------|
| `environmentServiceNameAzureRM` | `ARM_*` environment variables | TerraformTaskV4 task wrapper + azurerm provider fallback |
| `-var` flags | `var.client_id`, `var.client_secret` etc. | `provider "azurerm"` block in `main.tf` |

**In `main.tf`** the provider is configured explicitly:
```hcl
provider "azurerm" {
  client_id     = var.client_id       ← fed by -var flags
  client_secret = var.client_secret   ← fed by -var flags
  tenant_id     = var.tenant_id
  subscription_id = var.subscription_id
}
```

So `-var` flags are what actually authenticate the provider.
`environmentServiceNameAzureRM` is required by the task itself (mandatory field for
plan/apply commands) and sets ARM_* as a backup path.

---

## What Happens Without It

If `environmentServiceNameAzureRM` is removed from the task:

- `TerraformTaskV4@4` refuses to run `plan` or `apply` — it is a **required input**
- The task will fail with: `Input required: environmentServiceNameAzureRM`

Even if credentials are passed via `-var` flags, the task still demands the service
connection be specified.

---

## Service Connection vs Variable Group — Key Difference

| | Service Connection (`azure-sc-terraform`) | Variable Group (`terraform-secret-vars`) |
|---|---|---|
| Stored in | Azure DevOps Service Connections | Azure DevOps Library |
| Used by | Azure DevOps tasks (TerraformTaskV4, AzureCLI, etc.) | Pipeline variables (referenced as `$(VAR_NAME)`) |
| Credentials visible in pipeline logs | Never | Never (if marked secret) |
| Purpose | Authenticate Azure DevOps tasks to Azure | Supply variable values to pipeline steps |

Both point to the same Service Principal — they are two different ways to consume the same credentials.

---

## Summary

`environmentServiceNameAzureRM: 'azure-sc-terraform'` does three things:

1. **Satisfies the task requirement** — TerraformTaskV4 requires it for plan/apply
2. **Sets ARM_* environment variables** — available to Terraform as a fallback auth path
3. **Identifies which Azure subscription** the task is operating against
