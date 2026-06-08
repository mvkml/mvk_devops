---
name: NOTE-018_state_drift_manual_delete
description: What happens to Terraform state when a resource is manually deleted from Azure, and options to fix state drift
metadata:
  type: project
---

# NOTE-018 — Terraform State Drift: Resource Manually Deleted from Azure
**Date:** 2026-06-08  
**Context:** Resource group manually deleted from Azure portal; state file on VIDHYA may still reference it

---

## Why the Resource Group Was Never Created

The CI pipeline (`001_RG_MCPDevOps01_Init`) only runs:

```
terraform init → terraform validate → terraform plan → publish artifact
```

**It does NOT run `terraform apply`.** Plan only shows what WOULD be created.  
No apply = no resources created in Azure. This is by design for a CI pipeline.

---

## What Is State Drift?

When you delete a resource **manually in Azure** (portal, CLI) without using `terraform destroy`:

```
Terraform state file says:   resource group EXISTS ✓
Azure reality:               resource group DELETED ✗
```

These two are out of sync — this is called **state drift**.

```
Yesterday:
  Azure Portal → deleted resource group manually
  Terraform state file on VIDHYA → still says it exists
  Result: state and Azure are out of sync
```

---

## Do You Need to Reset State on VIDHYA?

**Short answer: No — not immediately. Terraform handles drift automatically on next plan/apply.**

Here is what happens on next `terraform plan`:

1. Terraform runs a **refresh** — it queries Azure for the current state of all resources in the state file
2. Azure responds: resource group does not exist
3. Terraform updates its in-memory view: resource group is gone
4. Plan output shows: `+ azurerm_resource_group.rg will be created`

On next `terraform apply`: Terraform recreates the resource group in Azure and updates the state file.

**You do not need to manually reset state for this scenario.**

---

## State Reset Options — When and Why

| Option | Command | When to use |
|--------|---------|-------------|
| Let Terraform self-heal | Just run `terraform apply` | Resource deleted manually — Terraform detects and recreates |
| Remove resource from state | `terraform state rm <resource>` | You want to abandon the resource (not recreate it) |
| Refresh state | `terraform refresh` | Sync state file with Azure without changing anything |
| Delete state file | Delete `terraform.tfstate` | Nuclear option — Terraform forgets everything, treats all as new |

---

## Where Is the State File on VIDHYA?

The `terraform/main.tf` in MCPDevOps01 has **no backend block**:

```hcl
terraform {
  required_providers { ... }
  # No backend block — local state stored as pipeline artifact
}
```

This means state is stored:
- **During pipeline run:** `$(System.DefaultWorkingDirectory)/terraform/terraform.tfstate` on VIDHYA disk
- **After pipeline run:** Published as pipeline artifact `bootstrap-tfstate` (by `PublishPipelineArtifact@1`)
- **Next run:** Downloaded via `DownloadPipelineArtifact@2` at start of pipeline

```
Run N ends   → state published as artifact
Run N+1 starts → artifact downloaded → state restored → terraform runs against it
```

---

## Current Situation for MCPDevOps01

| Item | Status |
|------|--------|
| Resource group in Azure | Deleted manually yesterday |
| State file on VIDHYA | May still reference the resource group |
| Last pipeline run result | Failed (Terraform Init error — not yet fixed) |
| State artifact in ADO | May exist from a previous successful run |

**Recommended next step** (after fixing the init step per [[NOTE-016_terraform_init_script_vs_task]]):
1. Run the plan pipeline — Terraform will detect resource group is missing and show `+ will be created`
2. Run an apply pipeline — Terraform recreates the resource group
3. No manual state reset needed

---

## Rule

> **Never manually delete Azure resources that Terraform manages.**  
> Always use `terraform destroy` or remove via pipeline.  
> Manual deletion causes state drift — Terraform can recover from it, but it adds complexity.

---

## Related Notes

- [[NOTE-012_why_init_before_destroy]] — init always required before any terraform command
- [[NOTE-016_terraform_init_script_vs_task]] — fix the init step before running any pipeline
