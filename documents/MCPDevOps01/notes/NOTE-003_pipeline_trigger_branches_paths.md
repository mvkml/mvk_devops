# NOTE-003 — Pipeline Trigger: branches + paths
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — `001_RG_MCPDevOps01.yml`

---

## What This Trigger Does

```yaml
trigger:
  branches:
    include:
      - main
  paths:
    include:
      - terraform/**
```

The pipeline runs automatically **only when BOTH conditions are true at the same time:**

1. The push is to the `main` branch
2. At least one changed file is inside the `terraform/` folder (any subfolder or file)

---

## How to Read It

| Part | Meaning |
|------|---------|
| `trigger:` | This is a CI trigger — fires on every `git push` |
| `branches: include: main` | Only watch the `main` branch |
| `paths: include: terraform/**` | Only react if a file under `terraform/` changed |

`**` means "any file at any depth" — so `terraform/main.tf`, `terraform/modules/rg/main.tf`, etc. all match.

---

## When the Pipeline Fires

| Scenario | Fires? |
|----------|--------|
| Push `terraform/main.tf` to `main` | YES |
| Push `terraform/variables.tf` to `main` | YES |
| Push `pipelines/001_RG_MCPDevOps01.yml` to `main` | NO — `pipelines/` not in paths |
| Push `README.md` to `main` | NO — not under `terraform/` |
| Push `terraform/main.tf` to a feature branch | NO — not `main` |

---

## Why Use paths Filter?

Without `paths`, every push to `main` triggers the pipeline — even a README change.  
With `paths: include: terraform/**`, the pipeline only runs when Terraform code actually changes.  
This avoids unnecessary plan runs and saves pipeline minutes.

---

## Common Variations

```yaml
# Watch multiple folders
paths:
  include:
    - terraform/**
    - pipelines/**

# Exclude a specific file
paths:
  include:
    - terraform/**
  exclude:
    - terraform/README.md

# Watch all changes (remove paths filter entirely)
trigger:
  branches:
    include:
      - main
```

---

## Manual Run

The `trigger` block only controls automatic runs.  
You can always trigger the pipeline manually from Azure DevOps → Pipelines → Run pipeline,  
regardless of what files changed or what branch you are on.
