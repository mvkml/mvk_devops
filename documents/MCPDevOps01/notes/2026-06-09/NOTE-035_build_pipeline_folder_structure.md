---
name: note-035-build-pipeline-folder-structure
description: "Folder and file structure produced by the build pipeline — agent workspace, ADO artifact, and state file location"
metadata:
  type: project
  originSessionId: current
---

# NOTE-035 — Build Pipeline Folder/File Structure
**Date:** 2026-06-09  
**Context:** What the build pipeline produces — agent workspace, artifact, and state file

---

## During Build — VIDHYA Agent Workspace (temporary per run)

```
C:\azagent\A1\_work\1\s\
└── terraform\                    ← TF_WORKING_DIR (checked out from repo)
    ├── main.tf                   ← terraform code
    ├── variables.tf
    ├── outputs.tf
    ├── .terraform\               ← created by terraform init
    │   └── providers\
    │       └── azurerm\          ← downloaded provider plugin
    ├── .terraform.lock.hcl       ← created by terraform init (version lock)
    └── tfplan                    ← created by terraform plan -out=tfplan (BINARY)
```

---

## After Build — ADO Artifact (permanent until next build)

Artifact name: `terraform-plan`  
Published by: `PublishBuildArtifacts@1` with `PathtoPublish: $(TF_WORKING_DIR)`

```
terraform-plan/
├── main.tf
├── variables.tf
├── outputs.tf
├── .terraform\
│   └── providers\
│       └── azurerm\
├── .terraform.lock.hcl
└── tfplan                        ← what release pipeline consumes
```

---

## Why Entire Folder is Uploaded

`PathtoPublish: '$(TF_WORKING_DIR)'` uploads the **entire** terraform/ folder.  
This means everything init and plan created inside that folder is included automatically.

## State File — NOT in Artifact

Lives separately and permanently on VIDHYA:
```
C:\terraform-state\mcpdevops01\
└── terraform.tfstate             ← written by apply, read by plan & destroy
```

**Why not in artifact:** backend path `C:/terraform-state/mcpdevops01/terraform.tfstate` is **outside** `TF_WORKING_DIR`. `PathtoPublish` only uploads what is inside the working directory — state file is in a separate location so it is never included.

---

## File Creation Summary

| File | Created by | In Artifact? | Purpose |
|------|-----------|--------------|---------|
| `tfplan` | `terraform plan` | YES | Instructions for apply |
| `.terraform/` | `terraform init` | YES | Provider plugins |
| `.terraform.lock.hcl` | `terraform init` | YES | Version lock |
| `terraform.tfstate` | `terraform apply` | NO | State — lives on VIDHYA |

---

## Related Notes
- [[NOTE-033_state_flow_clarification]] — state flow across all pipelines
- [[NOTE-016_terraform_init_script_vs_task]] — why script init is used
