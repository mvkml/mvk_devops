# NOTE-007 — DownloadPipelineArtifact@2 Task
**Date:** 2026-06-08  
**Context:** Pipeline artifact download — state file pattern

---

## The Task

```yaml
- task: DownloadPipelineArtifact@2
  displayName: 'Download Previous State (if exists)'
  continueOnError: true
  inputs:
    artifactName: 'bootstrap-tfstate'
    targetPath: '$(TF_WORKING_DIR)'
```

---

## What It Does

Downloads an artifact named `bootstrap-tfstate` from a **previous pipeline run**
and places it into `$(TF_WORKING_DIR)` (the `terraform/` folder on the agent).

The artifact typically contains the `terraform.tfstate` file published by an earlier run.

---

## What is `continueOnError: true`?

```yaml
continueOnError: true
```

If the artifact does not exist (e.g. first ever run — nothing published yet),
the task fails but the pipeline **does not stop**. It continues to the next step.

| Run | Artifact exists? | Task result | Pipeline continues? |
|-----|-----------------|-------------|-------------------|
| First run | No | Failed (warning) | YES — continues |
| Second run onwards | Yes | Success | YES |

Without `continueOnError: true`, the first run would fail entirely because there
is no artifact yet to download.

---

## Why This Pattern Exists

This is used when the **Terraform state file must be carried between pipeline runs**
but there is no persistent storage available on the agent.

### Typical flow:
```
Run 1: terraform apply → publish tfstate as artifact
Run 2: download artifact → restore tfstate → terraform plan/apply → publish updated tfstate
Run 3: download artifact → ...
```

The artifact acts as a substitute for a remote backend.

---

## MCPDevOps01 — Does NOT Need This Task

In MCPDevOps01, this task is **not required** because:

| | MCPDevOps01 | Why this task was needed elsewhere |
|---|---|---|
| Agent | VIDHYA (self-hosted, persistent) | Microsoft-hosted (wiped after every run) |
| State storage | `C:\terraform-state\mcp-devops01\terraform.tfstate` on disk | No persistent disk — state lost after run |
| State survival | Survives between runs automatically | Must be saved as artifact and restored |

On VIDHYA, the state file stays on disk between runs — no download needed.

---

## Where You Would See This Task

- Bootstrap pipelines that run on Microsoft-hosted agents
- Any pipeline using `backend "local"` on a non-persistent agent
- Projects that have not yet set up Azure Blob Storage for remote state

---

## Related Task — PublishPipelineArtifact (the other half)

```yaml
- task: PublishPipelineArtifact@1
  inputs:
    artifactName: 'bootstrap-tfstate'
    targetPath: '$(TF_WORKING_DIR)/terraform.tfstate'
```

This saves the state file after `terraform apply` so the next run can download it.
`Download` and `Publish` always come in pairs when using this pattern.
