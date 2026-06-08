---
name: NOTE-024_terraform_state_file_local_path
description: Terraform state file local path on VIDHYA agent after Release-3 apply; file listing and what each file is
metadata:
  type: project
---

# NOTE-024 — Terraform State File: Local Path on VIDHYA Agent
**Date:** 2026-06-08  
**Context:** After Release-3 of `RP_MCPDevOps01_Pipelines` succeeded — `terraform apply` wrote state to VIDHYA agent

---

## State File Path

```
C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate
```

| Path segment | Meaning |
|---|---|
| `C:\azagent\A1\_work\` | Agent work root |
| `r1\` | Release working directory (r1 = Release-1 internal ID, same folder reused) |
| `a\` | Artifacts root (`$(System.DefaultWorkingDirectory)`) |
| `_001_RG_MCPDevOps01_Init\` | Artifact source alias |
| `terraform-plan\` | Artifact name |
| `terraform.tfstate` | State file written by `terraform apply` |

---

## File Listing After Release-3

```
C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\

Name                  LastWriteTime         Length
----                  -------------         ------
.terraform/           08-06-2026 16:29:58          ← provider plugins (terraform init)
.gitkeep              08-06-2026 16:29:57   0       ← empty placeholder
.terraform.lock.hcl   08-06-2026 16:29:57   1186    ← provider version lock
main.tf               08-06-2026 16:29:57   1551    ← resource definitions
outputs.tf            08-06-2026 16:29:57   855     ← output definitions
terraform.tfstate     08-06-2026 16:31:53   12252   ← STATE FILE ← written by apply
terraform.tfvars      08-06-2026 16:29:57   276     ← variable values
tfplan                08-06-2026 16:29:57   5166    ← binary plan file (input to apply)
variables.tf          08-06-2026 16:29:58   1152    ← variable declarations
```

> **Key timestamp:** `terraform.tfstate` is `16:31:53` — 2 minutes after all other files (`16:29`).  
> That delta is exactly when `terraform apply` completed writing state.

---

## Which File Is the State File

| File | State-related? | Purpose |
|------|---------------|---------|
| `terraform.tfstate` | **YES — this is the state file** | Records all resources created in Azure |
| `tfplan` | No (plan) | Binary plan file — input to apply |
| `.terraform/` | No | Provider plugins from init |
| `.terraform.lock.hcl` | No | Provider version lock |
| `main.tf` | No | Resource definitions |
| `variables.tf` | No | Variable declarations |
| `terraform.tfvars` | No | Variable values |
| `outputs.tf` | No | Output definitions |
| `.gitkeep` | No | Empty git placeholder |

---

## Verify State Contents

```powershell
Get-Content "C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate" |
  ConvertFrom-Json |
  Select-Object -ExpandProperty resources |
  Select-Object type, name
```

Expected output after Release-3:
```
type                          name
----                          ----
azurerm_resource_group        terraform_state_rg
azurerm_storage_account       terraform_state_sa
azurerm_storage_container     terraform_state_container
```

---

## Important — State Is Ephemeral Here

This state file lives on the VIDHYA agent's local disk. It is **not persisted** beyond the release agent job unless:

1. Published as a pipeline artifact (add `PublishBuildArtifacts@1` step to release pipeline), OR
2. Migrated to remote backend (Azure Storage — the `mcptfstate2ea7f68f` account just created)

The next logical step is to configure remote backend so state is stored in the Azure Storage container `tfstate`.

---

## Related Notes

- [[NOTE-018_state_drift_manual_delete]] — what happens when state drifts from reality
- [[NOTE-022_release_pipeline_stage1_config]] — release pipeline task configuration
- [[NOTE-023_release_pipeline_artifact_download]] — artifact download paths in release pipeline
