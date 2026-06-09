---
name: note-038-release-pipeline-summary
description: "Complete summary of Release pipeline — what it reads, what it does, what it produces, state outcome"
metadata:
  type: project
  originSessionId: current
---

# NOTE-038 — Release Pipeline Summary
**Date:** 2026-06-09  
**Context:** Final summary note for release pipeline understanding

---

## Purpose
Release pipeline downloads the build artifact and runs terraform apply.  
It CREATES or UPDATES Azure resources.  
It WRITES the state file after apply completes.

---

## What It Reads

| Input | Location | Purpose |
|-------|----------|---------|
| `tfplan` | ADO artifact `terraform-plan` (from build) | Exact instructions — what to create/update |
| `terraform.tfstate` | `C:\terraform-state\mcpdevops01\` on VIDHYA | Current state — backend reads automatically |

---

## What It Does (Step by Step)

| Step | Command | What Happens |
|------|---------|-------------|
| 1 | Download artifact | Downloads `terraform-plan` artifact from linked build |
| 2 | `TerraformInstaller` | Installs terraform on agent |
| 3 | `terraform init` | Configures backend — connects to state file on VIDHYA |
| 4 | Approval gate | Waits for manual approval before proceeding |
| 5 | `terraform apply tfplan` | Creates/updates Azure resources as per tfplan |
| 6 | State written | terraform writes updated `terraform.tfstate` to backend path |

---

## What It Produces

| Output | Location | Notes |
|--------|----------|-------|
| Azure resources | Azure Portal | Resource group, storage account, container etc. |
| `terraform.tfstate` | `C:\terraform-state\mcpdevops01\` on VIDHYA | Written automatically by backend |
| `tfplan` | Consumed — gone | One-time use, not saved after apply |

---

## Key Rule — Stale Plan

If apply already ran once (state serial changed) and you try to run the same release again:
```
Error: Saved plan is stale
```
**Fix:** Run a new build pipeline first → generates fresh tfplan against current state → then create new release.

---

## Approval Gate

Release pipeline has an approval gate before apply stage.  
No Azure changes happen until manually approved in ADO.

---

## What Release Pipeline Does NOT Do

- Does NOT generate tfplan — that comes from build pipeline
- Does NOT manually copy or archive state — backend handles it automatically
- Does NOT destroy resources — that is the destroy pipeline

---

## Disabled Task — Save Terraform State

Previously had a "Save Terraform State" task that tried to copy tfstate from artifact path.  
**Disabled** — redundant because `backend "local"` writes state directly to VIDHYA archive path.  
No manual copy needed.

---

## Related Notes
- [[NOTE-037_build_pipeline_summary]] — build pipeline that feeds this release
- [[NOTE-034_release_pipeline_run_history]] — Release 12 and 13 run history and errors
- [[NOTE-033_state_flow_clarification]] — full state flow across all pipelines
- [[NOTE-026_release_pipeline_troubleshooting]] — earlier troubleshooting history
