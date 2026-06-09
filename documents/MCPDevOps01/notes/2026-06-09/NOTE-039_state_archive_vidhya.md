---
name: note-039-state-archive-vidhya
description: "How terraform state is archived on VIDHYA agent — backend local path, who reads/writes, why it is permanent"
metadata:
  type: project
  originSessionId: current
---

# NOTE-039 — State Archiving on VIDHYA Agent
**Date:** 2026-06-09  
**Context:** Final summary note for state management and archiving on VIDHYA

---

## State Archive Location

Single permanent path on VIDHYA agent:
```
C:\terraform-state\mcpdevops01\terraform.tfstate
```

Configured in `main.tf`:
```hcl
backend "local" {
  path = "C:/terraform-state/mcpdevops01/terraform.tfstate"
}
```

---

## Why This Location?

| Reason | Detail |
|--------|--------|
| Permanent | Survives across all builds and releases — not wiped between runs |
| Shared | All pipelines (build, release, destroy) point to same path |
| Automatic | terraform reads/writes here automatically — no manual copy needed |
| Outside workspace | Agent workspace (`C:\azagent\...`) is wiped per run — state must live outside |

---

## Who Reads and Writes State

| Pipeline | Operation | What Happens |
|----------|-----------|-------------|
| Build pipeline | READ | `terraform plan` reads state to calculate diff |
| Release pipeline | WRITE | `terraform apply` writes updated state after creating resources |
| Destroy pipeline | READ + WRITE | `terraform destroy` reads state → deletes resources → writes empty state |

---

## State File Lifecycle

```
First run (no state):
  C:\terraform-state\mcpdevops01\    ← folder created by build pipeline Step 2
  (no terraform.tfstate yet)
  terraform plan → "3 to add" (nothing exists)
  terraform apply → creates resources → writes terraform.tfstate (serial 1)

Re-run (state exists):
  terraform plan → reads state → "0 to add, 0 to change, 0 to destroy" (already exists)
  terraform apply → no-op → state serial unchanged

After destroy:
  terraform destroy → deletes all resources → writes empty state (serial N+1)
```

---

## State Serial

Every time apply or destroy writes state, the serial number increments:

| Event | Serial |
|-------|--------|
| Fresh state (empty) | 0 |
| After first apply | 1 |
| After second apply | 2 |
| After destroy | 3 |

**Stale plan rule:** tfplan embeds the serial at plan time. If serial changes before apply runs → "Saved plan is stale" error.

---

## Folder Structure on VIDHYA

```
C:\terraform-state\                   ← root archive (shared for all projects)
└── mcpdevops01\                      ← TF_STATE_KEY — one folder per project
    └── terraform.tfstate             ← state file written by apply
```

For multiple projects:
```
C:\terraform-state\
├── mcpdevops01\
│   └── terraform.tfstate
├── mcpdevops02\
│   └── terraform.tfstate
└── project-xyz\
    └── terraform.tfstate
```

---

## Key Rule — No Manual Copy Needed

Old thinking: manually copy state into workspace before plan.  
Correct: `backend "local"` with absolute path handles everything automatically.  
Build pipeline Step 2 only creates the folder — terraform reads state directly from archive path.

---

## Related Notes
- [[NOTE-037_build_pipeline_summary]] — build pipeline reads state
- [[NOTE-038_release_pipeline_summary]] — release pipeline writes state
- [[NOTE-033_state_flow_clarification]] — full state flow diagram
- [[NOTE-024_terraform_state_file_local_path]] — state file path details
