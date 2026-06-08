---
name: NOTE-019_pipeline_001_init_success
description: Pipeline 001_RG_MCPDevOps01_Init run #34 succeeded after fix — all steps passed on VIDHYA agent
metadata:
  type: project
---

# NOTE-019 — Pipeline `001_RG_MCPDevOps01_Init` — First Successful Run
**Date:** 2026-06-08  
**Context:** Run #34 succeeded after applying `script: terraform init` fix (see [[NOTE-016_terraform_init_script_vs_task]])

---

## Pipeline Details

| Property | Value |
|----------|-------|
| Pipeline name | `001_RG_MCPDevOps01_Init` |
| Pipeline ID | 17 |
| ADO folder | `MCPDevOps01\001_Rg` |
| YAML file | `/pipelines/003_Pipeline_RG_MCPDevOps01_init.yml` |
| Pool | `MCP_VISH` |
| Agent | VIDHYA |

---

## Run #34 — All Steps Succeeded

| Step | Result |
|------|--------|
| Initialize job | succeeded |
| Checkout MCPDevOps01@main | succeeded |
| Install Terraform 1.7.5 | succeeded |
| Terraform Init | **succeeded** |
| Terraform Validate | succeeded |
| Terraform Plan | succeeded |
| Publish Terraform Plan Artifact | succeeded |
| Finalize Job | succeeded |

**Artifact published:** `terraform-plan`

---

## Run History

| Run | Created (UTC) | Result | Root Cause |
|-----|--------------|--------|------------|
| #28 | 2026-06-07T18:32Z | succeeded | Earlier baseline working run |
| #30 | 2026-06-07T20:06Z | failed | `TerraformTaskV4` init — `backendServiceArm` error |
| #32 | 2026-06-08T04:10Z | failed | Same error — `backendType: 'local'` ignored by task v4.241.36 |
| #33 | 2026-06-08T04:49Z | failed | Transition — fix not yet applied |
| **#34** | **2026-06-08T05:04Z** | **succeeded** | New file `003_Pipeline_RG_MCPDevOps01_init.yml` with `script: terraform init` |

---

## What Fixed It

Created a new YAML file `003_Pipeline_RG_MCPDevOps01_init.yml` replacing the init task:

```yaml
# ❌ Old — failed (TerraformTaskV4 ignores backendType: local)
- task: TerraformTaskV4@4
  inputs:
    command: 'init'
    backendType: 'local'

# ✅ New — works (bypasses task wrapper validation)
- script: terraform init
  displayName: 'Terraform Init'
  workingDirectory: '$(TF_WORKING_DIR)'
```

---

## VIDHYA Agent — Confirmed Working

- VIDHYA (pool `MCP_VISH`) picked up run #34
- Agent home: `C:\azagent\A1`
- Status: Online
- All Terraform steps executed on VIDHYA successfully

---

## Current State After Run #34

| Item | Status |
|------|--------|
| Pipeline | Working |
| Plan artifact | Published (`terraform-plan`) |
| Resource group in Azure | NOT created — plan only, no apply |
| Terraform state on VIDHYA | Reflects plan output only |

**Next step:** Create an Apply pipeline to actually create the resource group in Azure.

---

## Related Notes

- [[NOTE-016_terraform_init_script_vs_task]] — why script step was needed
- [[NOTE-017_corrected_init_pipeline_yaml]] — corrected YAML reference
- [[NOTE-018_state_drift_manual_delete]] — state drift from manual resource deletion
