---
name: note-034-release-pipeline-run-history
description: "Release 12 and 13 run history — Save State task error, stale plan error, root causes and fixes"
metadata: 
  node_type: memory
  type: project
  originSessionId: 4478f7fa-583c-42ad-a625-c6775cb2e59c
---

# NOTE-034 — Release Pipeline Run History (Release 12 & 13)
**Date:** 2026-06-09  
**Context:** First end-to-end apply run after RG deletion and clean state

---

## Release 12 — Partial Success

| Task | Result |
|------|--------|
| Terraform Init | Succeeded |
| Terraform Apply | **Succeeded** — 3 resources created in Azure |
| Save Terraform State | **Failed** — "The system cannot find the file specified" |

**Why Save State failed:** Task tried to copy `terraform.tfstate` from the release artifact workspace path. But since `main.tf` uses `backend "local" { path = "C:/terraform-state/mcpdevops01/terraform.tfstate" }`, apply writes state directly to the backend path — no state file in the artifact folder. The copy source didn't exist.

**Fix applied:** Disabled the "Save Terraform State" task in `RP_MCPDevOps01_Pipelines`. Not needed — backend handles state directly.

**Side effect:** Apply wrote state to `C:\terraform-state\mcpdevops01\terraform.tfstate` with serial 1.

---

## Release 13 — Stale Plan Error

| Task | Result |
|------|--------|
| Terraform Apply | **Failed** — "Saved plan is stale" |

**Why:** 
- Build `20260609.3` created tfplan when state was empty (serial 0)
- Release 12 apply ran → state serial became 1
- Release 13 tried to apply the same tfplan (serial 0) → mismatch → stale

**Fix:** Run a NEW build first to generate a fresh tfplan against serial 1 state, then create a new release.

---

## Key Learning
- "Save Terraform State" task is redundant when using `backend "local"` — remove it
- "Saved plan is stale" = apply already ran and changed state serial; old tfplan is no longer valid
- Always run a new build after any state change before creating a new release

---

## Related Notes
- [[NOTE-026_release_pipeline_troubleshooting]] — previous stale plan issues
- [[NOTE-033_state_flow_clarification]] — state flow across pipelines
- [[NOTE-029_state_fix_option_a_publish_artifact]] — Save State task design (now obsolete)
