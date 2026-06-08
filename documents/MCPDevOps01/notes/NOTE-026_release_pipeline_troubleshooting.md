---
name: NOTE-026_release_pipeline_troubleshooting
description: Step-by-step issues and fixes during RP_MCPDevOps01_Pipelines Release-1 to Release-3; two root causes fixed before apply succeeded
metadata:
  type: project
---

# NOTE-026 — Release Pipeline: Issues and Fixes (Release-1 to Release-3)
**Date:** 2026-06-08  
**Pipeline:** `RP_MCPDevOps01_Pipelines` (Classic Release Pipeline)  
**Outcome:** Release-3 succeeded — 3 Azure resources created

---

## Summary of All Releases

| Release | Result | Root Cause |
|---------|--------|-----------|
| Release-1 | FAILED | Wrong working directory path (`/terraform` suffix) |
| Release-2 | FAILED | Same path issue — redeployment uses old definition snapshot |
| Release-3 (attempt 1) | FAILED | `-var` flags illegal when applying a saved plan file |
| Release-3 (attempt 2) | **SUCCEEDED** | Both fixes applied; 3 resources created |

---

## Issue 1 — Terraform Init: `Container path not found`

### Error

```
Container path not found:
'C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\terraform'
```

### Affected Releases
Release-1, Release-2

### Root Cause

The build pipeline (`001_RG_MCPDevOps01_Init`) publishes the artifact with:

```yaml
PathtoPublish: '$(TF_WORKING_DIR)'   # $(TF_WORKING_DIR) = the terraform folder itself
```

This means the **artifact root IS the terraform folder contents** — there is no `/terraform` subfolder inside the artifact.

The release pipeline working directory was initially configured as:

```
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/terraform
```

The `/terraform` at the end does not exist — that IS the root of the artifact.

### Fix

Removed `/terraform` from the working directory of both tasks and from the tfplan path.

**Task 2 — Terraform Init (Command Line Script):**

| Field | Before (WRONG) | After (CORRECT) |
|-------|---------------|----------------|
| Working directory | `...terraform-plan/terraform` | `...terraform-plan` |

**Task 3 — Terraform Apply (TerraformTaskV4):**

| Field | Before (WRONG) | After (CORRECT) |
|-------|---------------|----------------|
| Working directory | `...terraform-plan/terraform` | `...terraform-plan` |
| tfplan path in commandOptions | `...terraform-plan/terraform/tfplan` | `...terraform-plan/tfplan` |

**Correct paths after fix:**

```
Working directory : $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan
tfplan path       : $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

---

## Issue 2 — Release-2 Still Failed After Path Fix

### What Happened

Path fix was applied to the release pipeline definition. Release-2 was redeployed — it still failed with the same error.

### Root Cause

Classic Release Pipeline redeployment uses a **snapshot of the definition at the time the release was created** — not the current definition.

Release-2 was created BEFORE the path fix was applied. Redeploying Release-2 replayed the old (broken) definition.

### Fix

Create a **new release** (Release-3) after the fix is saved.  
New release picks up the current definition — including all fixes.

> **Rule:** After editing a classic release pipeline definition, always create a NEW release. Never redeploy an existing release to pick up definition changes.

---

## Issue 3 — Terraform Apply: Cannot Use `-var` with Saved Plan

### Error

```
The -var and -var-file options cannot be used when applying a saved plan file,
because a saved plan includes the variable values that were set when it was created.
```

### Affected Release
Release-3 (first attempt)

### Root Cause

The release pipeline Task 3 (Terraform Apply) `commandOptions` included `-var` flags:

```
-auto-approve
-var="client_id=$(ARM_CLIENT_ID)"
-var="client_secret=$(ARM_CLIENT_SECRET)"
-var="tenant_id=$(ARM_TENANT_ID)"
-var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

When applying a **saved plan file** (`tfplan`), variable values are already baked into the binary plan.  
Terraform does not allow overriding them at apply time — it errors out.

### Fix

Removed all `-var` flags from `commandOptions`. Only kept `-auto-approve` and the plan file path:

```
-auto-approve
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

---

## Final Working Configuration — Task 3 (Terraform Apply)

| Field | Correct Value |
|-------|--------------|
| Task | `TerraformTaskV4@4` |
| Command | `apply` |
| Working directory | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |
| commandOptions | `-auto-approve $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan` |
| Azure subscription | `azure-sc-terraform` |

---

## Release-3 — Final Success

```
Terraform Init    → succeeded
Terraform Apply   → succeeded

Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

### Resources Created in Azure

| Resource | Name | Time |
|----------|------|------|
| `azurerm_resource_group` | `rg-terraform-state` | 15s |
| `azurerm_storage_account` | `mcptfstate2ea7f68f` | 1m 16s |
| `azurerm_storage_container` | `tfstate` | 0s |

---

## Key Lessons Learned

| # | Lesson |
|---|--------|
| 1 | `PathtoPublish: '$(TF_WORKING_DIR)'` publishes the **folder contents** as artifact root — no extra subfolder |
| 2 | Always verify artifact path by checking what `PathtoPublish` points to in the build pipeline YAML |
| 3 | Classic release pipeline redeployment uses definition snapshot — must create a new release after editing |
| 4 | `terraform apply <planfile>` does NOT accept `-var` flags — variables are baked into the plan at `terraform plan` time |
| 5 | `-var` flags are only valid with `terraform plan` or `terraform apply` without a saved plan file |

---

## Related Notes

- [[NOTE-022_release_pipeline_stage1_config]] — Stage 1 task config (corrected paths)
- [[NOTE-023_release_pipeline_artifact_download]] — artifact download path structure
- [[NOTE-019_pipeline_001_init_success]] — build pipeline that publishes the terraform-plan artifact
- [[NOTE-016_terraform_init_script_vs_task]] — why Command Line used for init, not TerraformTaskV4
