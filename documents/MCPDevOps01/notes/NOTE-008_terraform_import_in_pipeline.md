# NOTE-008 — terraform import in a Pipeline (PowerShell task)
**Date:** 2026-06-08  
**Context:** Bootstrap pipeline — import existing resource group into Terraform state

---

## The Task

```yaml
- powershell: |
    Write-Host "Importing existing resource group into state if it exists in Azure..."
    $importArgs = @(
      "import",
      "-var=client_id=$(ARM_CLIENT_ID)",
      "-var=client_secret=$(ARM_CLIENT_SECRET)",
      "-var=tenant_id=$(ARM_TENANT_ID)",
      "-var=subscription_id=$(ARM_SUBSCRIPTION_ID)",
      "azurerm_resource_group.terraform_state_rg",
      "/subscriptions/$(ARM_SUBSCRIPTION_ID)/resourceGroups/rg-terraform-state"
    )
    & terraform @importArgs
    Write-Host "Import exit code: $LASTEXITCODE (0=imported, non-zero=not found or already in state)"
  displayName: 'Import Existing Resource Group (if exists)'
  workingDirectory: '$(TF_WORKING_DIR)'
  continueOnError: true
```

---

## What `terraform import` Does

Brings an **existing Azure resource** into Terraform state **without creating or destroying it**.

```
terraform import <resource-address-in-tf> <azure-resource-id>
```

| Part | Value in this task | Meaning |
|------|--------------------|---------|
| Resource address | `azurerm_resource_group.terraform_state_rg` | The resource block name in `main.tf` |
| Azure resource ID | `/subscriptions/.../resourceGroups/rg-terraform-state` | The actual ARM resource ID in Azure |

After import, Terraform knows about the resource and will manage it going forward.
Without import, if the resource already exists in Azure but not in state,
`terraform apply` would fail with a "resource already exists" error.

---

## Why This Step Exists in the Pipeline

**Problem:** The resource group `rg-terraform-state` may already exist in Azure from a
previous manual creation or a prior pipeline run that lost its state file.

**Without import:**
- Terraform has no record of it in state
- `terraform apply` tries to create it → Azure says "already exists" → **FAIL**

**With import:**
- Terraform reads the existing resource from Azure and records it in state
- `terraform apply` sees it already matches the config → no change needed → **SUCCESS**

---

## PowerShell Splatting — `@()` Array

```powershell
$importArgs = @(
  "import",
  "-var=client_id=$(ARM_CLIENT_ID)",
  ...
)
& terraform @importArgs
```

`@importArgs` passes the array as individual arguments to `terraform`.
Equivalent to running:
```powershell
terraform import -var="client_id=..." -var="client_secret=..." azurerm_resource_group.terraform_state_rg /subscriptions/.../resourceGroups/rg-terraform-state
```

Splatting is used here because the argument list is long — it keeps the code readable.

---

## `$LASTEXITCODE` — What the Exit Codes Mean

```powershell
Write-Host "Import exit code: $LASTEXITCODE (0=imported, non-zero=not found or already in state)"
```

| Exit Code | Meaning |
|-----------|---------|
| `0` | Import succeeded — resource found in Azure and added to state |
| `1` | Resource not found in Azure (does not exist yet) |
| `1` | Resource already in state (was imported on a previous run) |

The Write-Host line is for debugging — lets you see in pipeline logs what happened
without the pipeline caring about the result.

---

## `continueOnError: true` — Same Pattern as NOTE-007

If the import fails (resource not found or already in state), the pipeline continues.

| Scenario | Import result | Pipeline continues? |
|----------|--------------|-------------------|
| RG exists in Azure, not in state | Exit 0 — imported | YES |
| RG does not exist in Azure yet | Exit 1 — not found | YES — terraform apply will create it |
| RG already in state | Exit 1 — already managed | YES — no action needed |

---

## MCPDevOps01 — Does NOT Need This Task

MCPDevOps01 manages a plain resource group (`rg-mcp-dev-01`) that does not exist yet.
First run will create it fresh. No prior state, no existing resource to import.

This task is specific to **bootstrap pipelines** where the infrastructure may already
exist from a prior manual setup.

---

## When You Would Add `terraform import` to a Pipeline

- Re-running a bootstrap after state was lost
- Taking over management of manually created Azure resources
- Any "adoption" scenario where Terraform starts managing existing infra
