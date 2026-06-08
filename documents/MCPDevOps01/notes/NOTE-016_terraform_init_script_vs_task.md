---
name: NOTE-016_terraform_init_script_vs_task
description: Why terraform init must use script step not TerraformTaskV4 — backendType local is ignored by task v4.241.36
metadata:
  type: project
---

# NOTE-016 — Use `script: terraform init` Not `TerraformTaskV4` for Init
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — `TerraformTaskV4@4` init still failing after `backendType: 'local'` fix

---

## The Problem

Even after adding `backendType: 'local'` (see [[NOTE-013_init_backendType_local_fix]]), the pipeline
continued to fail on **run #30** and **run #32** — both AFTER the fix was committed:

```
2026-06-08T04:10:49Z  Starting: Terraform Init
##[error]Error: Input required: backendServiceArm
2026-06-08T04:11:01Z  Finishing: Terraform Init
```

**Root cause:** `TerraformTaskV4@4` version `4.241.36` ignores `backendType: 'local'` and still
validates `backendServiceArm` regardless. The input is accepted in the YAML but has no effect.

---

## The Fix — Replace Task with Script Step

### CHANGE THIS (remove the entire block)

```yaml
# ❌ REMOVE — TerraformTaskV4 init fails with backendServiceArm error on local backend
    - task: TerraformTaskV4@4
      displayName: 'Terraform Init'
      inputs:
        provider: 'azurerm'
        command: 'init'
        workingDirectory: '$(TF_WORKING_DIR)'
        backendType: 'local'              # this input is ignored by task v4.241.36
```

### REPLACE WITH (plain script step)

```yaml
# ✅ USE THIS — bypasses TerraformTaskV4 wrapper validation entirely
    - script: terraform init
      displayName: 'Terraform Init'
      workingDirectory: '$(TF_WORKING_DIR)'
```

---

## Why Script Step Works

`script: terraform init` calls the Terraform binary directly.  
There is no task wrapper — no input validation, no `backendServiceArm` check.  
Terraform reads the backend from `main.tf` and initialises accordingly.

`TerraformTaskV4@4` wraps `terraform init` with its own validation layer.
That validation layer demands `backendServiceArm` for any `azurerm` provider run,
even if `backendType: 'local'` is set.

| | `TerraformTaskV4@4` init | `script: terraform init` |
|---|---|---|
| Task wrapper validation | Yes — checks `backendServiceArm` | No — direct binary call |
| `backendType: 'local'` respected | No (v4.241.36 bug/limitation) | N/A |
| Works with local backend | No | Yes |

---

## Evidence

| Run | Created | Result | Note |
|-----|---------|--------|------|
| #28 | 2026-06-07T18:32Z | succeeded | Before local backend was used |
| #30 | 2026-06-07T20:06Z | failed | AFTER `backendType: 'local'` fix committed — still failed |
| #32 | 2026-06-08T04:10Z | failed | AFTER `backendType: 'local'` fix committed — still failed |

---

## Precedent in Same Repo

The bootstrap pipeline (`azure-pipelines-bootstrap.yml`) in MCPDevOps01 already uses this pattern:

```yaml
- script: terraform init
  displayName: 'Terraform Init (Local State)'
  workingDirectory: '$(TF_WORKING_DIR)'
```

It works. Use the same approach.

---

## Rule

> For any pipeline using `backend "local"` or no backend block:  
> **Always use `script: terraform init`** — never `TerraformTaskV4@4` for the init step.

Use `TerraformTaskV4@4` only for `validate`, `plan`, `apply`, `destroy` — not `init` with local backend.

---

## File to Update in ADO

**Repo:** MCPDevOps01  
**File:** `/pipelines/002_Pipeline_RG_MCPDevOps01_Init.yml`  
**Pipeline name in ADO:** `001_RG_MCPDevOps01_Init` (renamed from `001_RG_MCPDevOps01`)
