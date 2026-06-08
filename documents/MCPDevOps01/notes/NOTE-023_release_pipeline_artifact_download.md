---
name: NOTE-023_release_pipeline_artifact_download
description: Classic Release Pipeline Agent Job — artifact download options; automatic vs manual Download Build Artifacts task
metadata:
  type: project
---

# NOTE-023 — Release Pipeline: Agent Job Artifact Download
**Date:** 2026-06-08  
**Context:** `RP_MCPDevOps01_Pipelines` Stage 1 — Agent Job settings for artifact download

---

## Agent Job Settings

| Field | Value |
|-------|-------|
| Display name | `Agent Job` (or rename to `Terraform Apply`) |
| Agent pool | `MCP_VISH` |
| Artifact download | See options below |

---

## Option A — Automatic Download (Recommended)

Leave artifact download as **default** — ADO automatically downloads all linked artifacts before any task runs.

- No extra task needed
- Artifacts land at:

```
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/
```

Tasks reference this path directly. This is the simplest approach since the artifact is already linked in the Artifacts box.

---

## Option B — Manual Download Task

Uncheck auto-download on Agent Job, then add as **first task** in Stage 1:

| Field | Value |
|-------|-------|
| Task | `Download Build Artifacts` |
| Display name | `Download terraform-plan` |
| Download artifacts produced by | `Specific build pipeline` |
| Project | `Master Control Program` |
| Build pipeline | `001_RG_MCPDevOps01_Init` |
| Build version | `Latest` |
| Artifact name | `terraform-plan` |
| Destination directory | `$(System.DefaultWorkingDirectory)/terraform-plan` |

Use this only when you need fine control over which artifact version to download.

---

## Artifact Path After Download

```
$(System.DefaultWorkingDirectory)
  └── _001_RG_MCPDevOps01_Init      ← artifact source alias
        └── terraform-plan          ← artifact name
              └── terraform         ← subfolder (Terraform working directory)
                    ├── main.tf
                    ├── variables.tf
                    └── tfplan      ← plan file used by terraform apply
```

---

## Full Stage 1 Task Order (with Option A)

```
Agent Job (pool: MCP_VISH, auto-download ON)
  ├── [Artifact auto-downloaded before tasks start]
  ├── 1. Terraform tool installer   → installs terraform 1.7.5
  ├── 2. Command Line Script        → terraform init
  └── 3. TerraformTaskV4 apply      → terraform apply tfplan
```

---

## Related Notes

- [[NOTE-022_release_pipeline_stage1_config]] — full Stage 1 task configuration
- [[NOTE-021_apply_pipeline_yaml]] — YAML-based alternative for reference
- [[NOTE-019_pipeline_001_init_success]] — build pipeline producing the terraform-plan artifact
