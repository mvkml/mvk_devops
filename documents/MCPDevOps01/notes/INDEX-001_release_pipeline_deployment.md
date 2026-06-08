---
name: INDEX-001_release_pipeline_deployment
description: Index of all notes covering the MCPDevOps01 release pipeline deployment journey — from plan-only CI to successful terraform apply via RP_MCPDevOps01_Pipelines
metadata:
  type: project
---

# INDEX-001 — Release Pipeline Deployment Journey
**Date:** 2026-06-08  
**Scope:** Notes covering why apply was needed, how the release pipeline was configured, all issues faced, fixes applied, and final state after success

---

## The Story in One Paragraph

The CI pipeline (`001_RG_MCPDevOps01_Init`) only ran `terraform plan` — it never created any Azure resources. To actually create infrastructure, an apply pipeline was needed. A Classic Release Pipeline (`RP_MCPDevOps01_Pipelines`) was configured in ADO to consume the plan artifact and run `terraform apply`. Two separate errors blocked the first attempts: a wrong artifact path (extra `/terraform` suffix) and illegal `-var` flags on a saved plan file. After both fixes and creating a new release (Release-3), `terraform apply` succeeded and 3 Azure resources were created.

---

## Notes — In Order of the Journey

---

### 1. Why Was the Resource Group Not Created?

> **[NOTE-019 — Pipeline Init Success Run #34](NOTE-019_pipeline_001_init_success.md)**  
> Pipeline `001_RG_MCPDevOps01_Init` run #34 succeeded. All steps passed on VIDHYA agent. However, the pipeline only runs `terraform plan` — it does not create any resources. The plan artifact (`terraform-plan`) is published for consumption by an apply pipeline.

> **[NOTE-020 — Apply Pipeline Options](NOTE-020_apply_pipeline_options.md)**  
> Explains why `terraform plan` does not create resources. Compares two options to create an apply pipeline: Classic Release Pipeline (UI-based) vs Multi-stage YAML (modern). Multi-stage YAML recommended for consistency, but Classic Release Pipeline was used since `RP_MCPDevOps01_Pipelines` was already created in ADO.

---

### 2. Apply Pipeline Design

> **[NOTE-021 — Apply Pipeline YAML](NOTE-021_apply_pipeline_yaml.md)**  
> Complete YAML for `004_Pipeline_RG_MCPDevOps01_apply.yml` — the multi-stage YAML alternative (not used, kept as reference). Two stages: DownloadPlan + TerraformApply with ADO Environment approval gate. Key: `trigger: none`, `script: terraform init`, `TerraformTaskV4` for apply.

> **[NOTE-022 — Release Pipeline Stage 1 Config](NOTE-022_release_pipeline_stage1_config.md)**  
> How the Classic Release Pipeline Stage 1 was configured in the ADO UI — no YAML needed. Task order: TerraformInstaller → Command Line init → TerraformTaskV4 apply. Correct working directory and tfplan paths (updated after Release-3 fix). Variable group `terraform-secret-vars` linked.

> **[NOTE-023 — Release Pipeline Artifact Download](NOTE-023_release_pipeline_artifact_download.md)**  
> Agent Job artifact download options: Option A (automatic — recommended) vs Option B (manual Download Build Artifacts task). Artifact lands at `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/`.

---

### 3. Issues Faced and Fixes Applied

> **[NOTE-026 — Release Pipeline Troubleshooting](NOTE-026_release_pipeline_troubleshooting.md)**  
> **Main troubleshooting journal** — all issues from Release-1 to Release-3.  
>
> - **Issue 1 (Release-1, Release-2):** `Container path not found` — working directory had extra `/terraform` suffix that does not exist in the artifact. Fix: removed `/terraform` from working directory and tfplan path in Task 2 and Task 3.  
>
> - **Issue 2 (Release-2):** Path fix applied but Release-2 still failed — redeployment uses the definition snapshot at release creation time (before the fix). Fix: create a new release (Release-3).  
>
> - **Issue 3 (Release-3 attempt 1):** `Cannot use -var with saved plan file` — `-var` flags are illegal when applying a saved tfplan binary (variables already baked in at plan time). Fix: removed all `-var` flags from commandOptions.  
>
> - **Release-3 (attempt 2):** Succeeded. All 3 resources created.

---

### 4. Supporting Technical Notes

> **[NOTE-016 — script init vs TerraformTaskV4 init](NOTE-016_terraform_init_script_vs_task.md)**  
> TerraformTaskV4@4 v4.241.36 ignores `backendType: 'local'` and demands `backendServiceArm`. Workaround: use `script: terraform init` instead of the task for init step. Applied in both the build pipeline and the release pipeline.

> **[NOTE-018 — State Drift from Manual Delete](NOTE-018_state_drift_manual_delete.md)**  
> If a resource is manually deleted from Azure, the state file goes out of sync. No manual fix needed — `terraform apply` self-heals by recreating the missing resource.

---

### 5. After Successful Apply

> **[NOTE-024 — Terraform State File Local Path](NOTE-024_terraform_state_file_local_path.md)**  
> Terraform state file location on VIDHYA agent after Release-3:  
> `C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate`  
> File is ephemeral — needs migration to remote backend (the `mcptfstate2ea7f68f` storage account just created).

> **[NOTE-025 — .terraform.lock.hcl](NOTE-025_terraform_lock_hcl.md)**  
> `.terraform.lock.hcl` is a provider version lock file — not related to state. Created by `terraform init`. Pins the exact `azurerm` provider version and checksum. Should be committed to git.

---

## Final Result — Resources Created by Release-3

| Resource Type | Name | Notes |
|---------------|------|-------|
| `azurerm_resource_group` | `rg-terraform-state` | Resource group for Terraform remote backend |
| `azurerm_storage_account` | `mcptfstate2ea7f68f` | Storage account for state files |
| `azurerm_storage_container` | `tfstate` | Container inside storage account |

---

## Key Rules Derived from This Journey

| Rule | Source |
|------|--------|
| Check `PathtoPublish` in build pipeline to know the artifact root — there is no extra subfolder | [NOTE-026 Issue 1](NOTE-026_release_pipeline_troubleshooting.md) |
| After editing a classic release pipeline definition, always create a NEW release | [NOTE-026 Issue 2](NOTE-026_release_pipeline_troubleshooting.md) |
| `terraform apply <planfile>` does not accept `-var` flags — variables are baked into the plan | [NOTE-026 Issue 3](NOTE-026_release_pipeline_troubleshooting.md) |
| Use `script: terraform init` for local backend — TerraformTaskV4 init is broken for local backend | [NOTE-016](NOTE-016_terraform_init_script_vs_task.md) |
