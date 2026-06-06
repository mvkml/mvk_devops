# TDD-B00-002 — MCPBootstrap Build Pipeline
**Version:** 20260604_004852_mcpbootstrap_build_pipeline  
**Step:** B0-7 — Create Build Pipeline for MCPBootstrap  
**Status:** COMPLETED

---

## What Was Done

Created an Azure DevOps Build Pipeline named `MCPBootstrap-CI` linked to the `MCPBootstrap` repository using the REST API (`POST /build/definitions`).

**Result:**
- Pipeline ID   : `5`
- Pipeline Name : `MCPBootstrap-CI`
- YAML File     : `pipelines/azure-pipelines-bootstrap.yml`
- Repository    : `MCPBootstrap`

---

## What a Build Pipeline Definition Is

A **Build Pipeline Definition** is the configuration record in Azure DevOps that tells it:
- Which repository to watch for changes
- Which YAML file contains the pipeline steps
- Which agent queue to use by default
- What triggers to listen on (branch, PR, manual)

It is not the actual run — it is the template. When the pipeline runs, Azure DevOps creates a **Build Run** from this definition.

---

## YAML Pipeline vs Classic Pipeline

| | YAML Pipeline (this project) | Classic Designer Pipeline |
|-|------------------------------|--------------------------|
| Definition stored | In the Git repository (as `.yml`) | In Azure DevOps database only |
| Version controlled | Yes — changes tracked in Git | No — no history |
| Portable | Yes — can be copied to another org | No — tied to the org |
| `process.type` in API | `2` | `1` |

---

## Key API Fields

| Field | Value | Why |
|-------|-------|-----|
| `process.type` | `2` | YAML pipeline mode |
| `quality` | `1` | Active definition (not a draft) |
| `process.yamlFilename` | `pipelines/azure-pipelines-bootstrap.yml` | Path inside the repo |
| `repository.type` | `TfsGit` | Azure DevOps Git repo (as opposed to GitHub) |
| `repository.defaultBranch` | `refs/heads/main` | Branch to trigger on |
| `queue.id` | `8` (Hosted Ubuntu) | Default queue for the definition — YAML `pool:` block overrides at runtime |

---

## Why queue.id Is Just a Placeholder

The YAML file already specifies the agent:
```yaml
pool:
  vmImage: ubuntu-latest
```

Azure DevOps resolves `ubuntu-latest` to the current Microsoft-hosted Ubuntu image at run time. The `queue.id` in the definition body is required by the API but is overridden by the YAML pool specification during execution.

---

## Agent Queue vs Agent Pool

| Term | Scope | Used In |
|------|-------|---------|
| Agent Pool | Global (organization-wide) | `GET /distributedtask/pools` |
| Agent Queue | Project-scoped | `GET /{project}/distributedtask/queues` — **required for build definitions** |

The REST API for build definitions requires a project-scoped queue ID, not a global pool ID. Queue ID `8` maps to "Hosted Ubuntu 1604" in this Azure DevOps organization.

---

## What Happens When This Pipeline Runs (B0-8)

1. Azure DevOps spins up a fresh `ubuntu-latest` agent VM
2. Downloads `MCPBootstrap` repository source
3. Loads variable group `terraform-secret-vars` (ARM credentials)
4. Downloads `bootstrap-tfstate` pipeline artifact (if previous run exists)
5. Runs `terraform init` (local backend — no azurerm backend block)
6. Runs `terraform validate`
7. Runs `terraform apply -auto-approve`
8. Publishes `terraform.tfstate` as `bootstrap-tfstate` artifact
9. Agent VM is destroyed

After step 8, `rg-terraform-state` and `samcpterraformstate` exist in Azure.

---

## Script Reference

`powershell/repository-00/step_b00_07_create_build_pipeline.ps1`
