---
name: NOTE-028_destroy_pipeline_fix_plan
description: Step-by-step fix plan for RP_MCPDevOps01_Destroy before first run — 4 fixes, sequence, and decision on state file approach
metadata:
  type: project
---

# NOTE-028 — Destroy Pipeline: Fix Plan
**Date:** 2026-06-08  
**Context:** `RP_MCPDevOps01_Destroy` has 4 issues (see [[NOTE-027_destroy_pipeline_review]]) — must fix all before running

---

## Fix Sequence

```
Step 1  Link variable group          → ADO UI   (you)
Step 2  Add pre-deployment approval  → ADO UI   (you)
Step 3  Fix commandOptions           → API      (Claude)
Step 4  Fix state file               → Decision required (see below)
Step 5  Re-run apply pipeline        → so state lands in correct location
Step 6  Run destroy pipeline         → create release → approve → deploy
```

---

## Step 1 — Link Variable Group (ADO UI)

**Where:** `RP_MCPDevOps01_Destroy` → Edit → Variables tab → Variable groups → Link variable group

| Field | Value |
|-------|-------|
| Variable group | `terraform-secret-vars` |
| Contains | `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID` |

> Cannot be done via API — must use ADO UI.

---

## Step 2 — Add Pre-Deployment Approval (ADO UI)

**Where:** `RP_MCPDevOps01_Destroy` → Edit → Pipeline tab → `Stage Destroy` → person icon (left edge of stage box)

| Field | Value |
|-------|-------|
| Approvals | Enabled |
| Approvers | Your ADO user |
| Timeout | 30 days (default) |

> `terraform destroy` is irreversible — human approval gate is mandatory before stage runs.  
> Cannot be done via API — must use ADO UI.

---

## Step 3 — Fix commandOptions (API)

**Current (WRONG):**
```
-auto-approve $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

**Fixed (CORRECT):**
```
-auto-approve
-var="client_id=$(ARM_CLIENT_ID)"
-var="client_secret=$(ARM_CLIENT_SECRET)"
-var="tenant_id=$(ARM_TENANT_ID)"
-var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
```

> `tfplan` is an apply plan binary — passing it to `terraform destroy` is wrong.  
> `terraform destroy` reads the state file directly; it does not use a plan file.  
> `-var` flags are required because terraform variables are used in the provider config.

---

## Step 4 — Fix State File (Decision Required)

`terraform destroy` needs `terraform.tfstate` to know what resources to delete.  
State was written to VIDHYA's local disk during Release-3 — not published as an artifact.

### Option A — Publish State Artifact (Quick Fix)

Add `PublishBuildArtifacts@1` task to `RP_MCPDevOps01_Pipelines` (apply release pipeline) after Terraform Apply:

| Field | Value |
|-------|-------|
| PathtoPublish | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |
| ArtifactName | `terraform-state` |

Then configure destroy pipeline to also download `terraform-state` artifact before destroy runs.

| | |
|--|--|
| Effort | Low |
| Reliability | Fragile — state tied to pipeline artifacts |
| Recommended | Short-term workaround only |

---

### Option B — Remote Backend (Recommended)

Migrate terraform to use the Azure Storage account created by Release-3 as the state backend.  
This is the **exact purpose** of `rg-terraform-state` / `mcptfstate2ea7f68f` / `tfstate`.

**Backend config to add to `main.tf`:**
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "mcptfstate2ea7f68f"
    container_name       = "tfstate"
    key                  = "mcpdevops01.tfstate"
  }
}
```

**Migration steps:**
1. Update `main.tf` with backend block above
2. Commit and push to MCPDevOps01 repo
3. On VIDHYA — run `terraform init -migrate-state` in terraform working directory
4. State moves from local file → Azure Storage blob
5. Both apply and destroy pipelines automatically find state in Azure Storage

| | |
|--|--|
| Effort | Medium |
| Reliability | Proper — state always in Azure, accessible from any agent run |
| Recommended | **Yes — long-term correct architecture** |

---

## Comparison

| | Option A | Option B |
|--|---------|---------|
| Effort | Low | Medium |
| State location | Pipeline artifact (ephemeral) | Azure Storage (persistent) |
| Works across agents | No — tied to VIDHYA artifact | Yes |
| Purpose of storage account | Ignored | Used as intended |
| Long-term correct | No | **Yes** |

---

## After Fixes — Run Order

```
1. Complete Steps 1–4 above
2. Re-run 001_RG_MCPDevOps01_Init (build pipeline) → new artifact with updated main.tf
3. Create new release in RP_MCPDevOps01_Pipelines → approve → apply runs → state in Azure Storage
4. Create release in RP_MCPDevOps01_Destroy → approve → destroy runs → reads state from Azure Storage
```

---

## Related Notes

- [[NOTE-027_destroy_pipeline_review]] — all issues identified in pre-fix review
- [[NOTE-022_release_pipeline_stage1_config]] — apply pipeline config for reference
- [[NOTE-026_release_pipeline_troubleshooting]] — same pattern of issues from apply pipeline journey
- [[NOTE-024_terraform_state_file_local_path]] — current state file location on VIDHYA
