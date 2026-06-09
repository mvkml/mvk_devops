---
name: note-033-state-flow-clarification
description: "Clarification of terraform state flow across build, apply, destroy pipelines — what each stage does with state"
metadata: 
  node_type: memory
  type: project
  originSessionId: 4478f7fa-583c-42ad-a625-c6775cb2e59c
---

# NOTE-033 — Terraform State Flow Clarification
**Date:** 2026-06-09  
**Context:** Session clarification of how state is read/written across all pipelines

---

## State Archive Location
Single shared path on VIDHYA used by ALL pipelines:
```
C:\terraform-state\mcpdevops01\terraform.tfstate
```
`main.tf` has `backend "local" { path = "C:/terraform-state/mcpdevops01/terraform.tfstate" }` — terraform reads/writes here automatically.

---

## What Each Stage Does With State

| Pipeline | Stage | State Action |
|----------|-------|-------------|
| Build (003_init) | `terraform init` | Configures backend — tells terraform WHERE state lives |
| Build (003_init) | `terraform plan` | READS state from archive path — generates diff |
| Release (apply) | `terraform apply` | CREATES/UPDATES state — writes resources to state file |
| Destroy | `terraform destroy` | READS state → destroys resources → WRITES empty state |

---

## Build Pipeline — No Copy Needed
Old approach: manually copy state into working directory before init.  
New approach: backend "local" handles state directly — no copy needed.  
Step 2 only creates the directory if it doesn't exist, then checks if state file is present.

---

## tfplan Artifact
- `terraform plan -out=tfplan` saves binary plan file
- Not human-readable — view with `terraform show tfplan`
- Published as ADO artifact `terraform-plan`
- Release pipeline downloads artifact → runs `terraform apply tfplan`
- This ensures apply does EXACTLY what plan said

---

## Folder Structure

**ADO Repo:**
```
MCPDevOps01/
├── terraform/        ← .tf files
└── pipelines/        ← pipeline YAMLs
```

**VIDHYA agent workspace (per build run):**
```
C:\azagent\A1\_work\1\s\terraform\
├── main.tf, variables.tf, outputs.tf
├── .terraform\           ← providers (from init)
└── tfplan                ← binary plan (from plan)
```

**VIDHYA state archive (permanent):**
```
C:\terraform-state\mcpdevops01\
└── terraform.tfstate     ← written by apply, read by plan & destroy
```

---

## Current Status (2026-06-09)
- Resource group `rg-terraform-state` was **deleted** from Azure Portal to save cost
- State file has `"resources": []` — empty
- Azure and state are now in sync (both empty) — terraform import NOT needed
- Next step: run build → release (apply) → apply will create resources + write state
- terraform import plan is cancelled — no longer needed

---

## Related Notes
- [[NOTE-016_terraform_init_script_vs_task]] — why script init instead of TerraformTaskV4 init
- [[NOTE-029_state_fix_option_a_publish_artifact]] — Option A state sharing design
- [[NOTE-024_terraform_state_file_local_path]] — state file path on VIDHYA
