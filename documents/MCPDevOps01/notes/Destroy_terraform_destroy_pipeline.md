# Destroy — Terraform Destroy Pipeline Pattern
**Date:** 2026-06-08  
**Context:** MCPDevOps01 — separate destroy pipeline design

---

## Why a Separate Pipeline for Destroy

`terraform destroy` is **irreversible** — it deletes real Azure resources.

| | Build Pipeline (plan/apply) | Destroy Pipeline |
|---|---|---|
| Trigger | Auto on `git push` to `main` | **Manual only** — never auto |
| Purpose | Create / update infrastructure | Delete all managed infrastructure |
| Risk | Low — creates resources | **High — deletes resources** |
| Approval gate | Optional | **Strongly recommended** |

Never put `terraform destroy` in the same pipeline as `plan` or `apply`.

---

## Pipeline YAML — `002_RG_MCPDevOps01_Destroy.yml`

```yaml
# -----------------------------------------------
# Azure DevOps Destroy Pipeline
# Project   : Master Control Program
# Repo      : MCPDevOps01
# Pipeline  : 002_RG_MCPDevOps01_Destroy
# Purpose   : terraform destroy — removes all managed resources
# WARNING   : This is irreversible. Run manually only.
# -----------------------------------------------

trigger: none   # NEVER auto-trigger destroy

pool:
  name: 'MCP_VISH'

variables:
  - group: terraform-secret-vars
  - name: TF_WORKING_DIR
    value: '$(System.DefaultWorkingDirectory)/terraform'
  - name: TF_VERSION
    value: '1.7.5'

stages:

- stage: TerraformDestroy
  displayName: 'Terraform Destroy'
  jobs:
  - job: DestroyJob
    displayName: 'Destroy All Managed Resources'
    steps:

    - task: TerraformInstaller@1
      displayName: 'Install Terraform $(TF_VERSION)'
      inputs:
        terraformVersion: '$(TF_VERSION)'

    - task: TerraformTaskV4@4
      displayName: 'Terraform Init'
      inputs:
        provider: 'azurerm'
        command: 'init'
        workingDirectory: '$(TF_WORKING_DIR)'
        backendType: 'local'

    - task: TerraformTaskV4@4
      displayName: 'Terraform Destroy'
      inputs:
        provider: 'azurerm'
        command: 'destroy'
        workingDirectory: '$(TF_WORKING_DIR)'
        commandOptions: >
          -auto-approve
          -var="client_id=$(ARM_CLIENT_ID)"
          -var="client_secret=$(ARM_CLIENT_SECRET)"
          -var="tenant_id=$(ARM_TENANT_ID)"
          -var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
        environmentServiceNameAzureRM: 'azure-sc-terraform'
```

---

## Key Differences from Apply Pipeline

| | Apply Pipeline | Destroy Pipeline |
|---|---|---|
| `trigger:` | `branches: include: main` | `trigger: none` |
| `command:` | `apply` | `destroy` |
| Steps | init → validate → plan → apply | init → destroy |
| validate step | Yes | Not needed |
| plan step | Yes | Not needed |

---

## `trigger: none` — What It Means

```yaml
trigger: none
```

Completely disables all automatic CI triggers.  
The pipeline can **only** be started by:
- Clicking **Run pipeline** manually in Azure DevOps
- A scheduled trigger (if explicitly added)
- Another pipeline calling it (if explicitly configured)

A `git push` to `main` will **not** start this pipeline even if `.tf` files change.

---

## `-auto-approve` on Destroy — Extra Caution

`-auto-approve` skips the confirmation prompt — same as apply.  
On destroy this is more dangerous:

```
Do you really want to destroy all resources?
  Terraform will destroy all your managed infrastructure.
  There is no undo. Only 'yes' will be accepted to confirm.

  Enter a value: yes     ← skipped by -auto-approve
```

Mitigation: Add an **Azure DevOps environment approval gate** so a human must
approve before the destroy job runs.

---

## Naming Convention for MCPDevOps01

| Pipeline | File | ADO Folder | Purpose |
|----------|------|-----------|---------|
| `001_RG_MCPDevOps01` | `001_RG_MCPDevOps01.yml` | `MCPDevOps01\001_Rg` | Plan (CI) |
| `002_RG_MCPDevOps01_Destroy` | `002_RG_MCPDevOps01_Destroy.yml` | `MCPDevOps01\001_Rg` | Destroy (manual) |

---

## What Destroy Does to the State File

After `terraform destroy` completes:
- All resources deleted in Azure
- `terraform.tfstate` updated — all resources marked as destroyed
- State file still exists at `C:\terraform-state\mcp-devops01\terraform.tfstate`
- Running `terraform apply` again after destroy will recreate everything from scratch
