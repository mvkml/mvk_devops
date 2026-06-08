---
name: NOTE-027_destroy_pipeline_review
description: Pre-fix review of RP_MCPDevOps01_Destroy and build pipeline 001_RG_MCPDevOps01_Init — all issues identified before any changes made
metadata:
  type: project
---

# NOTE-027 — Destroy Pipeline Pre-Fix Review
**Date:** 2026-06-08  
**Pipeline:** `RP_MCPDevOps01_Destroy` (Classic Release Pipeline, ID 5)  
**Status:** Not yet run — issues found before first execution

---

## Build Pipeline — `001_RG_MCPDevOps01_Init`

| Property | Value |
|----------|-------|
| ID | 17 |
| Pool | Azure Pipelines (Microsoft-hosted) |
| YAML file | `/pipelines/003_Pipeline_RG_MCPDevOps01_init.yml` |
| Repo | MCPDevOps01 |
| Branch | `main` |
| ADO Folder | `\MCPDevOps01\001_Rg` |
| Purpose | terraform init → validate → plan → publish artifact |

> The build pipeline publishes `terraform-plan` artifact containing terraform source files + `tfplan` binary.  
> It does **not** publish `terraform.tfstate` — state is written only during apply (Release-3).

---

## Release Pipeline — `RP_MCPDevOps01_Destroy`

| Property | Value |
|----------|-------|
| ID | 5 |
| ADO Path | `\MCP\RP_MCPDevOps01` |
| Artifact source | `_001_RG_MCPDevOps01_Init` (build pipeline ID 17) |
| Artifact version | Latest |
| Pool | MCP_VISH (ID 11) — VIDHYA agent |

---

## Stage: `Stage Destroy` — Task Configuration

| # | Task | Working Directory | commandOptions | Status |
|---|------|-------------------|----------------|--------|
| 1 | Install Terraform 1.7.5 | — | version: 1.7.5 | ✅ |
| 2 | Terraform Init (Command Line) | `.../_001_RG_MCPDevOps01_Init/terraform-plan` | `terraform init` | ✅ |
| 3 | TerraformTaskV4 destroy | `.../_001_RG_MCPDevOps01_Init/terraform-plan` | `-auto-approve .../tfplan` | ❌ |

Full working directory for Tasks 2 & 3:
```
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan
```

---

## Issues Found

### Issue 1 — No Variable Group Linked (High)

| Field | Current | Required |
|-------|---------|---------|
| Variable groups | **NONE** | `terraform-secret-vars` |

`terraform-secret-vars` contains `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`.  
Without it, `-var` flags in destroy commandOptions cannot resolve — terraform auth will fail.

**Fix:** Link `terraform-secret-vars` via Variables tab in ADO UI.

---

### Issue 2 — Wrong commandOptions on Destroy Task (High)

Current commandOptions:
```
-auto-approve $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/tfplan
```

`tfplan` is an **apply plan binary** — it was created by `terraform plan` to create resources.  
Passing it to `terraform destroy` is incorrect. Destroy reads the state file, not a plan file.

**Fix — correct commandOptions:**
```
-auto-approve
-var="client_id=$(ARM_CLIENT_ID)"
-var="client_secret=$(ARM_CLIENT_SECRET)"
-var="tenant_id=$(ARM_TENANT_ID)"
-var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
```

---

### Issue 3 — No Pre-Deployment Approval Gate (High)

| Field | Current | Required |
|-------|---------|---------|
| Pre-deploy approval | **NONE (automated)** | Human approval required |

`terraform destroy` is **irreversible** — deletes all managed Azure resources.  
Without an approval gate, the pipeline runs immediately after release creation with no human check.

**Fix:** Add pre-deployment approval on `Stage Destroy` — person icon (left edge of stage in Pipeline tab).

---

### Issue 4 — State File Not in Artifact (Critical)

The artifact downloaded from `_001_RG_MCPDevOps01_Init` contains:
```
terraform-plan/
  ├── main.tf
  ├── variables.tf
  ├── outputs.tf
  ├── terraform.tfvars
  ├── .terraform.lock.hcl
  └── tfplan
```

It does **NOT** contain `terraform.tfstate`.

State was written to VIDHYA's local disk during Release-3 apply:
```
C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate
```

The destroy pipeline runs in a fresh workspace — that state file is not there.  
`terraform destroy` with no state file will find **nothing to destroy**.

**Fix options:**

| Option | Approach | Effort |
|--------|----------|--------|
| A — Publish state artifact | Add `PublishBuildArtifacts@1` to apply release pipeline after apply; destroy pipeline downloads it | Low |
| B — Remote backend | Configure `azurerm` backend pointing to `mcptfstate2ea7f68f/tfstate`; state always accessible | Proper long-term fix |

---

## Summary Table

| # | Issue | Severity | Will pipeline fail? |
|---|-------|----------|---------------------|
| 1 | No variable group linked | High | Yes — auth vars missing |
| 2 | tfplan path in destroy commandOptions | High | Yes — wrong argument for destroy |
| 3 | No pre-deployment approval | High | No — but unsafe |
| 4 | State file not in artifact | Critical | No error, but destroys nothing |

---

## Related Notes

- [[NOTE-026_release_pipeline_troubleshooting]] — same issues pattern from apply pipeline (path fix, var flags)
- [[NOTE-022_release_pipeline_stage1_config]] — apply pipeline correct config for reference
- [[NOTE-024_terraform_state_file_local_path]] — where state file lives after apply (Release-3)
- [[NOTE-016_terraform_init_script_vs_task]] — why script init used (Task 2 already correct)
