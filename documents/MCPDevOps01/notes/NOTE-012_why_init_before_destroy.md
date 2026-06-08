# NOTE-012 — Why `terraform init` is Required Before Destroy
**Date:** 2026-06-08  
**Context:** Destroy pipeline — why init runs before destroy

---

## The Question

```yaml
# Why is init needed here?
- task: TerraformTaskV4@4
  displayName: 'Terraform Init'
  inputs:
    command: 'init'
    workingDirectory: '$(TF_WORKING_DIR)'

- task: TerraformTaskV4@4
  displayName: 'Terraform Destroy'
  inputs:
    command: 'destroy'
```

---

## What `terraform init` Sets Up

`terraform init` does two things that every other Terraform command depends on:

| What it does | Where |
|-------------|-------|
| Downloads provider plugins (azurerm) | `$(TF_WORKING_DIR)/.terraform/providers/` |
| Initialises the backend (reads state) | `$(TF_WORKING_DIR)/.terraform/` |

Without these two things in place, `terraform destroy` cannot run.

---

## Why Each Pipeline Run Needs Init

Every pipeline run starts with a **fresh checkout** of the repo from Azure DevOps.

```
Pipeline starts
    ↓
Agent checks out MCPDevOps01 repo
    ↓
terraform/ folder contains:
    main.tf        ← present (in git)
    variables.tf   ← present (in git)
    outputs.tf     ← present (in git)
    .terraform/    ← NOT present (in .gitignore, never committed)
```

The `.terraform/` folder — which contains provider binaries and backend config —
is **not stored in git**. It is generated locally by `terraform init`.

So on every run, whether it is plan, apply, or destroy:
1. Repo is checked out — no `.terraform/` folder
2. `terraform init` runs — downloads providers, sets up backend
3. The actual command (destroy, apply, plan) can now run

---

## What Happens Without Init

```
Error: Required plugins are not installed

The working directory has no Terraform configuration.

Run "terraform init" to install the necessary Terraform providers.
```

Or:

```
Error: Backend initialization required

The working directory must be initialized before running terraform destroy.
Run "terraform init".
```

Destroy fails immediately — it cannot find the azurerm provider binary.

---

## Does Init Download Providers Every Time?

Not necessarily. On VIDHYA (self-hosted agent), the provider is cached after the first run:

```
C:\azagent\A1\_work\_tool\terraform\   ← TerraformInstaller cache
```

But `.terraform/` inside the working directory is still recreated fresh each run
because it comes from a clean repo checkout.

`terraform init` is fast on repeat runs if the provider version has not changed —
it reuses the cached binary rather than downloading again.

---

## Rule — Init Always Runs First

```
Every terraform command sequence must start with init:

init → validate          (validate pipeline)
init → validate → plan   (CI build pipeline)
init → apply             (apply/release pipeline)
init → destroy           (destroy pipeline)
```

No exception. Init is not optional regardless of the command that follows.
