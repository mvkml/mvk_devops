---
name: NOTE-022_release_pipeline_stage1_config
description: Classic Release Pipeline RP_MCPDevOps01_Pipelines — Stage 1 task configuration for terraform apply (no YAML needed)
metadata:
  type: project
---

# NOTE-022 — Classic Release Pipeline: Stage 1 Configuration
**Date:** 2026-06-08  
**Context:** `RP_MCPDevOps01_Pipelines` — artifact already linked; Stage 1 needs tasks configured via ADO UI

---

## Key Fact — No YAML Required

Classic Release Pipelines in Azure DevOps are configured entirely in the UI.  
**No YAML file to create or commit to the repo.**  
All stages, tasks, variables, and approvals are set through the Releases UI.

| Pipeline type | YAML needed? | Where configured |
|---------------|-------------|-----------------|
| Build pipeline (CI) | Yes | YAML file in repo |
| Classic Release pipeline (CD) | **No** | ADO Releases UI only |

---

## Release Pipeline Details

| Property | Value |
|----------|-------|
| Pipeline name | `RP_MCPDevOps01_Pipelines` |
| Location | ADO → Pipelines → Releases |
| Artifact source | `_001_RG_MCPDevOps01_Init` (build pipeline) |
| Artifact name | `terraform-plan` |
| Stage | Stage 1 (1 job, 0 tasks — needs configuring) |

---

## Stage 1 — Full Task Configuration

Navigate to: **Releases → RP_MCPDevOps01_Pipelines → Edit → Tasks → Stage 1**

---

### Agent Job — Set Pool First

| Field | Value |
|-------|-------|
| Agent pool | `MCP_VISH` |

---

### Task 1 — Install Terraform

| Field | Value |
|-------|-------|
| Task | `Terraform tool installer` |
| Display name | `Install Terraform 1.7.5` |
| Terraform version | `1.7.5` |

---

### Task 2 — Terraform Init

| Field | Value |
|-------|-------|
| Task | `Command Line Script` |
| Display name | `Terraform Init` |
| Script | `terraform init` |
| Working directory | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |

> **Why Command Line, not TerraformTaskV4?**  
> TerraformTaskV4@4 v4.241.36 ignores `backendType: 'local'` and demands `backendServiceArm`.  
> Script step bypasses that validation. See [[NOTE-016_terraform_init_script_vs_task]].

---

### Task 3 — Terraform Apply

| Field | Value |
|-------|-------|
| Task | `Terraform` (TerraformTaskV4) |
| Display name | `Terraform Apply` |
| Provider | `azurerm` |
| Command | `apply` |
| Working directory | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |
| Additional command arguments | See below |
| Azure subscription | `azure-sc-terraform` |

**Additional command arguments:**
```
-auto-approve
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

> **Why no `-var` flags?**  
> Variables are baked into the saved plan file at `terraform plan` time.  
> Using `-var` with `terraform apply <planfile>` causes an error. See [[NOTE-026_release_pipeline_troubleshooting]].

---

## Artifact Path Breakdown

```
$(System.DefaultWorkingDirectory)
  └── _001_RG_MCPDevOps01_Init    ← artifact source alias (from Artifacts box)
        └── terraform-plan        ← artifact name (published by build pipeline)
              ├── main.tf
              ├── variables.tf
              ├── tfplan           ← plan file passed to apply
              └── terraform.tfstate (written here after apply)
```

> **Why no `/terraform` subfolder?**  
> Build pipeline uses `PathtoPublish: '$(TF_WORKING_DIR)'` — publishes the terraform folder contents as the artifact root.  
> There is no extra `/terraform` level inside the artifact. See [[NOTE-026_release_pipeline_troubleshooting]].

---

## Variables — Link Variable Group

Navigate to: **Variables tab → Variable groups → Link variable group**

| Variable group | Purpose |
|----------------|---------|
| `terraform-secret-vars` | ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID |

---

## Pre-deployment Approval (Recommended)

Navigate to: **Stage 1 → person icon (left edge) → Pre-deployment approvals**

| Field | Value |
|-------|-------|
| Approvals | Enabled |
| Approvers | Add your ADO user |
| Timeout | 30 days (default) |

Pipeline pauses before Stage 1 runs — approver clicks Approve in ADO UI.

---

## Task Order Summary

```
Agent job (pool: MCP_VISH)
  ├── 1. Terraform tool installer   → installs terraform 1.7.5
  ├── 2. Command Line Script        → terraform init (local backend)
  └── 3. TerraformTaskV4 apply      → terraform apply tfplan
```

---

## After Saving — Create a Release

1. Click **Save**
2. Click **Create release** → select latest build from `001_RG_MCPDevOps01_Init`
3. If approval gate set → approve when prompted
4. Stage 1 runs on VIDHYA → resource group created in Azure

---

## Related Notes

- [[NOTE-020_apply_pipeline_options]] — why classic release pipeline was chosen
- [[NOTE-021_apply_pipeline_yaml]] — YAML-based alternative (multi-stage) for reference
- [[NOTE-016_terraform_init_script_vs_task]] — why Command Line used for init, not TerraformTaskV4
- [[NOTE-019_pipeline_001_init_success]] — build pipeline producing the terraform-plan artifact
