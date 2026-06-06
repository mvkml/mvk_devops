# TDD-011 — Variable Group: terraform-secret-vars
**Version:** 20260604_001736_variable_group_creation  
**Step:** 6 — Create Variable Group  
**Status:** COMPLETED

---

## What Was Done

Created an Azure DevOps Variable Group named `terraform-secret-vars` in the **Master Control Program** project using the REST API (`POST /distributedtask/variablegroups`).

**Result:**
- Variable Group ID : **1**
- Variable Group Name : `terraform-secret-vars`
- Type : `Vsts`

---

## Why a Variable Group?

The CI/CD pipeline (both MCPBootstrap and MCPDevOps) needs 4 ARM credentials to authenticate Terraform against Azure. Hardcoding these in `azure-pipelines.yml` is a security violation. Azure DevOps Variable Groups provide:

| Feature | Benefit |
|---------|---------|
| Centralized storage | One place, referenced by both pipelines |
| Secret masking | `ARM_CLIENT_SECRET` value is encrypted and never shown in logs |
| UI management | Can rotate secrets without editing pipeline YAML |
| Audit trail | Azure DevOps tracks who changed what |

---

## Variables Stored

| Variable Name | Value | isSecret |
|---------------|-------|----------|
| `ARM_CLIENT_ID` | `5e06c8aa-def6-447e-a3dd-3505aea30251` | false (visible) |
| `ARM_CLIENT_SECRET` | _(encrypted — never shown)_ | **true** |
| `ARM_TENANT_ID` | `d4bedd23-f252-4975-8312-b195d1954be3` | false (visible) |
| `ARM_SUBSCRIPTION_ID` | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` | false (visible) |

> `ARM_CLIENT_SECRET` is stored encrypted in Azure DevOps and was never written to any file on disk.

---

## REST API Pattern Used

```
POST https://dev.azure.com/{org}/_apis/distributedtask/variablegroups?api-version=7.0
Authorization: Basic {Base64(:PAT)}
Content-Type: application/json
```

**Key fields in the body:**
- `type: "Vsts"` — standard Azure DevOps variable group (as opposed to Azure Key Vault-linked)
- `isSecret: true` — triggers encryption; value cannot be retrieved after creation
- `variableGroupProjectReferences` — links the group to the specific project so pipelines can reference it

---

## How Pipelines Use This Group

In `azure-pipelines.yml` and `azure-pipelines-bootstrap.yml`, the variable group is declared as:

```yaml
variables:
  - group: terraform-secret-vars
```

At runtime, Azure DevOps injects the 4 variables as environment variables. Terraform reads them automatically via the `ARM_*` naming convention recognized by the `azurerm` provider.

---

## Shared Resource

This variable group is **shared** between:
- **MCPBootstrap** pipeline (Repository 0) — needs ARM credentials to create `rg-terraform-state` + `samcpterraformstate`
- **MCPDevOps** pipeline (Repository 1) — needs ARM credentials to create `rg-mcp-dev`

Creating it once here covers both pipelines.

---

## Script Reference

`powershell/repository-01/step_06_create_variable_group.ps1`
