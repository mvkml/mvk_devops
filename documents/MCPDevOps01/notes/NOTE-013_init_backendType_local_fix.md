# NOTE-013 — Fix: backendServiceArm Required Error on Terraform Init
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — `terraform init` failing with backendServiceArm error

---

## The Error

```
##[error]Error: Input required: backendServiceArm
```

Seen in pipeline log:
```
Starting: Terraform Init
Task: Terraform v4.241.36
##[error]Error: Input required: backendServiceArm
Finishing: Terraform Init
```

---

## Root Cause

`TerraformTaskV4@4` defaults to expecting an `azurerm` backend.
When `command: 'init'` runs without `backendType` specified, the task assumes
Azure Blob Storage backend and requires `backendServiceArm` (a service connection
pointing to the storage account).

MCPDevOps01 uses `backend "local"` — no Azure storage account, no service connection
needed. But the task does not know this unless told explicitly.

---

## Fix — Add `backendType: 'local'`

```yaml
# BEFORE (fails)
- task: TerraformTaskV4@4
  displayName: 'Terraform Init'
  inputs:
    provider: 'azurerm'
    command: 'init'
    workingDirectory: '$(TF_WORKING_DIR)'

# AFTER (works)
- task: TerraformTaskV4@4
  displayName: 'Terraform Init'
  inputs:
    provider: 'azurerm'
    command: 'init'
    workingDirectory: '$(TF_WORKING_DIR)'
    backendType: 'local'              # ← tells the task: no Azure storage needed
```

---

## What `backendType: 'local'` Does

Tells `TerraformTaskV4@4` to skip the Azure backend configuration check.
The task no longer requires `backendServiceArm` or any backend connection inputs.
Terraform init runs with the `backend "local"` block in `main.tf`:

```hcl
backend "local" {
  path = "C:/terraform-state/mcp-devops01/terraform.tfstate"
}
```

---

## Rule — backendType Must Match main.tf

| `main.tf` backend | Required `backendType` in task | Required extra inputs |
|---|---|---|
| `backend "local"` | `backendType: 'local'` | None |
| `backend "azurerm"` | `backendType: 'selfConfigured'` or omit | `backendServiceArm`, `backendAzureRmStorageAccountName`, etc. |

---

## Files Updated With This Fix

- `repo-files/pipelines/001_RG_MCPDevOps01.yml` — init task updated
- `notes/Destroy_terraform_destroy_pipeline.md` — destroy pipeline init task updated
