---
name: note-037-build-pipeline-summary
description: "Complete summary of Build pipeline — what it reads, what it does, what it produces, folder structure"
metadata:
  type: project
  originSessionId: current
---

# NOTE-037 — Build Pipeline Summary
**Date:** 2026-06-09  
**Context:** Final summary note for build pipeline understanding

---

## Purpose
Build pipeline runs terraform init + validate + plan.  
It does NOT create or destroy any Azure resources.  
It produces a plan artifact for the release pipeline to consume.

---

## What It Reads

| Input | Location | Purpose |
|-------|----------|---------|
| `.tf` files | ADO repo → checked out to agent workspace | Defines desired infrastructure |
| `terraform.tfstate` | `C:\terraform-state\mcpdevops01\` on VIDHYA | Current state of Azure — what already exists |

---

## What It Does (Step by Step)

| Step | Command | What Happens |
|------|---------|-------------|
| 1 | `TerraformInstaller` | Installs terraform 1.7.5 on agent |
| 2 | `script: mkdir` | Creates state archive folder if not exists |
| 3 | `terraform init` | Configures backend — tells terraform WHERE state lives |
| 4 | `terraform validate` | Checks .tf files for syntax errors |
| 5 | `terraform plan -out=tfplan` | Reads state + .tf files → calculates diff → saves as tfplan |
| 6 | `PublishBuildArtifacts` | Uploads entire terraform/ folder as artifact `terraform-plan` |

---

## What It Produces — Artifact

Artifact name: `terraform-plan`

```
terraform-plan/
├── main.tf
├── variables.tf
├── outputs.tf
├── .terraform/               ← provider plugins (from init)
├── .terraform.lock.hcl       ← version lock (from init)
└── tfplan                    ← binary plan file (from plan) ← KEY FILE
```

---

## tfplan Key Facts

| Property | Detail |
|----------|--------|
| Name | User-chosen (`tfplan`) — not built-in terraform name |
| Format | Binary — not human-readable |
| View with | `terraform show tfplan` |
| Consumed by | `terraform apply tfplan` in release pipeline |
| One-time use | Yes — consumed by apply, not archived |
| Enterprise naming | `<project>_<env>_tfplan` e.g. `mcpdevops01_prod_tfplan` |

---

## What Build Pipeline Does NOT Do

- Does NOT create any Azure resources
- Does NOT write terraform.tfstate
- Does NOT archive state — state lives separately on VIDHYA

---

## Related Notes
- [[NOTE-035_build_pipeline_folder_structure]] — detailed folder structure
- [[NOTE-036_tfplan_naming_convention]] — tfplan naming details
- [[NOTE-033_state_flow_clarification]] — state flow across pipelines
- [[NOTE-016_terraform_init_script_vs_task]] — why script init is used
