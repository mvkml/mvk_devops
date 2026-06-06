# Technical Design Document — TDD-008
# How to Push the Build Pipeline File into the Repository
# Project  : MCPDevOps
# Version  : 20260603_170200_tdd_008_how_to_push_pipeline_file
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document explains:
- What `azure-pipelines.yml` is and why it exists
- What every section inside the file does
- How it was pushed into the `pipelines/` folder
- How Azure DevOps reads this file to run the Build Pipeline
- What the pipeline does step by step when triggered

---

## 1. What is `azure-pipelines.yml`?

`azure-pipelines.yml` is the Build Pipeline definition file.
It is written in YAML format and stored inside the repository.

When Azure DevOps sees this file, it knows exactly:
- When to trigger the pipeline (on which events)
- What machine to run it on
- Which secrets to read
- What steps to execute in order

This is called **Pipeline as Code** — the pipeline itself is version-controlled
just like the Terraform files. Any change to the pipeline is tracked in Git.

---

## 2. File Location in Repository

```
MCPDevOps/
└── pipelines/
    └── azure-pipelines.yml     ← This file
```

---

## 3. Full File Content and What Each Section Does

### Section 1 — Trigger

```yaml
trigger:
  branches:
    include:
      - main             ← Only trigger when code is pushed to main branch
  paths:
    include:
      - terraform/**     ← Only trigger when files inside terraform/ change
```

**What this means:**
- If someone pushes a change to `terraform/main.tf` → pipeline triggers
- If someone pushes a change to `README.md` → pipeline does NOT trigger
- If someone pushes to a feature branch → pipeline does NOT trigger
- Only changes to `terraform/` files on the `main` branch trigger the pipeline

This is an enterprise pattern — you do not want the pipeline running on
every single commit to every branch. Only production-ready code on `main`
triggers the CI process.

---

### Section 2 — Pool (Where the Pipeline Runs)

```yaml
pool:
  vmImage: 'ubuntu-latest'
```

**What this means:**
- Azure DevOps spins up a fresh Ubuntu Linux virtual machine for each run
- The machine is clean — nothing from a previous run is left behind
- After the pipeline finishes, the machine is destroyed
- This guarantees consistent, repeatable builds every time

---

### Section 3 — Variables

```yaml
variables:
  - group: terraform-secret-vars      ← Reads ARM secrets from Variable Group
  - name: TF_WORKING_DIR
    value: '$(System.DefaultWorkingDirectory)/terraform'
  - name: TF_VERSION
    value: '1.7.5'
```

**What this means:**
- `terraform-secret-vars` is the Variable Group we will create in Step 6
- At runtime, the pipeline reads `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, etc. from it
- `TF_WORKING_DIR` is a shortcut — points to the `terraform/` folder on the build agent
- `TF_VERSION` pins Terraform to version 1.7.5 — ensures consistent behaviour

---

### Section 4 — Stage: TerraformPlan

The pipeline has one stage with one job containing 5 steps.

```
Stage: TerraformPlan
  └── Job: TerraformPlanJob
        ├── Step 1: Install Terraform 1.7.5
        ├── Step 2: terraform init
        ├── Step 3: terraform validate
        ├── Step 4: terraform plan
        └── Step 5: Publish artifact
```

---

#### Step 1 — Install Terraform

```yaml
- task: TerraformInstaller@1
  displayName: 'Install Terraform $(TF_VERSION)'
  inputs:
    terraformVersion: '$(TF_VERSION)'    # 1.7.5
```

The Ubuntu VM does not have Terraform pre-installed.
This task downloads and installs Terraform 1.7.5 on the agent.

---

#### Step 2 — Terraform Init

```yaml
- task: TerraformTaskV4@4
  displayName: 'Terraform Init'
  inputs:
    provider: 'azurerm'
    command: 'init'
    workingDirectory: '$(TF_WORKING_DIR)'
    backendServiceArm: 'azure-sc-terraform'          ← Service Connection
    backendAzureRmResourceGroupName: 'rg-terraform-state'
    backendAzureRmStorageAccountName: 'samcpterraformstate'
    backendAzureRmContainerName: 'tfstate'
    backendAzureRmKey: 'terraform.tfstate'
```

`terraform init` does 3 things:
1. Downloads the `azurerm` provider plugin (~50MB)
2. Connects to the remote state backend (Azure Blob Storage)
3. Reads the existing state file to know what already exists in Azure

The `backendServiceArm` is the Service Connection (`azure-sc-terraform`).
This is how Terraform authenticates to Azure to access the storage account.

---

#### Step 3 — Terraform Validate

```yaml
- task: TerraformTaskV4@4
  displayName: 'Terraform Validate'
  inputs:
    provider: 'azurerm'
    command: 'validate'
    workingDirectory: '$(TF_WORKING_DIR)'
```

`terraform validate` checks:
- HCL syntax is correct (no missing braces, typos)
- Variable references are valid
- Resource types exist in the provider

**Important:** This does NOT call Azure. It only checks the code locally.
If this fails, the pipeline stops here — no further steps run.

---

#### Step 4 — Terraform Plan

```yaml
- task: TerraformTaskV4@4
  displayName: 'Terraform Plan'
  inputs:
    provider: 'azurerm'
    command: 'plan'
    workingDirectory: '$(TF_WORKING_DIR)'
    commandOptions: >
      -out=$(TF_WORKING_DIR)/tfplan
      -var="client_id=$(ARM_CLIENT_ID)"
      -var="client_secret=$(ARM_CLIENT_SECRET)"
      -var="tenant_id=$(ARM_TENANT_ID)"
      -var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
    environmentServiceNameAzureRM: 'azure-sc-terraform'
```

`terraform plan` does:
1. Authenticates to Azure using the ARM credentials from Variable Group
2. Calls Azure API to check what currently exists
3. Compares current state with desired state (defined in `main.tf`)
4. Produces a plan showing exactly what will change:

```
+ azurerm_resource_group.mcp_rg will be created
  + id       = (known after apply)
  + location = "centralindia"
  + name     = "rg-mcp-dev"
  + tags     = {
      + CreatedBy   = "AzureDevOps"
      + Environment = "Dev"
      + ManagedBy   = "Terraform"
      + Project     = "MasterControlProgram"
    }

Plan: 1 to add, 0 to change, 0 to destroy.
```

The `-out=tfplan` flag saves this plan to a file for the Release Pipeline to use.

**Important:** Nothing is created in Azure at this point. This is read-only.

---

#### Step 5 — Publish Artifact

```yaml
- task: PublishBuildArtifacts@1
  displayName: 'Publish Terraform Plan Artifact'
  inputs:
    PathtoPublish: '$(TF_WORKING_DIR)'
    ArtifactName: 'terraform-plan'
    publishLocation: 'Container'
```

This saves the entire `terraform/` folder (including the `tfplan` file)
as a Build Artifact named `terraform-plan`.

The Release Pipeline will download this artifact and run `terraform apply tfplan`.
This ensures the Release Pipeline applies exactly what the Build Pipeline planned —
no surprises, no drift.

---

## 4. Build Pipeline Flow — Complete Picture

```
git push to main branch (terraform/ file changed)
                │
                ▼
    Azure DevOps detects trigger
                │
                ▼
    Spins up fresh Ubuntu VM
                │
                ▼
    ┌───────────────────────────────────────┐
    │         Stage: TerraformPlan          │
    │                                       │
    │  1. Install Terraform 1.7.5           │
    │            ↓                          │
    │  2. terraform init                    │
    │     → Downloads azurerm provider      │
    │     → Connects to remote state        │
    │            ↓                          │
    │  3. terraform validate                │
    │     → Checks code syntax              │
    │     → No Azure calls                  │
    │            ↓                          │
    │  4. terraform plan                    │
    │     → Authenticates to Azure          │
    │     → Calculates what will change     │
    │     → Saves plan to tfplan file       │
    │            ↓                          │
    │  5. Publish artifact                  │
    │     → Saves terraform/ + tfplan       │
    │     → Named: terraform-plan           │
    └───────────────────────────────────────┘
                │
                ▼
    Build Pipeline: SUCCESS
    Artifact: terraform-plan (ready for Release Pipeline)
    Azure Resources Created: NONE (plan only)
```

---

## 5. How It Was Pushed

Same REST API method as Steps 2 and 3.

```powershell
$pipelineYml = [Convert]::ToBase64String(
                   [Text.Encoding]::UTF8.GetBytes(
                       (Get-Content "files\azure-pipelines.yml" -Raw)
                   )
               )
```

Single file pushed in one commit to `/pipelines/azure-pipelines.yml`.

---

## 6. Result — What Was Pushed

| Item | Value |
|------|-------|
| Push ID | `18` |
| Commit ID | `0715152aa487149738fa5da3cea810c7ca700ac5` |
| Commit Message | `Step 4: Push azure-pipelines.yml into pipelines/ folder` |
| Author | `vishnu kiran` |
| File Pushed | `/pipelines/azure-pipelines.yml` |
| Date | 2026-06-03 |

---

## 7. Phase 1 Complete — Repository Final State

```
MCPDevOps/
├── terraform/
│   ├── main.tf               ← Defines rg-mcp-dev resource group
│   ├── variables.tf          ← ARM credential + default variable definitions
│   ├── outputs.tf            ← Outputs after apply
│   └── terraform.tfvars      ← Non-sensitive default values
└── pipelines/
    └── azure-pipelines.yml   ← Build Pipeline definition (CI)
```

All 4 steps of Phase 1 (Repository Setup) are complete.

---

## 8. What Comes Next — Phase 2

Phase 2 is Azure DevOps configuration. Three things must be created
before the pipeline can run:

| Step | Task | Why Needed |
|------|------|-----------|
| 5 | Azure Storage Account | Terraform remote state — without it, `terraform init` fails |
| 6 | Variable Group | ARM secrets — without it, `terraform plan` cannot authenticate |
| 7 | Service Connection | Azure trust — without it, pipeline cannot talk to Azure |

---

## 9. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-004_repository_and_pipeline_steps.md | Full 13-step plan |
| TDD-007_how_to_push_terraform_files.md | Step 3 — Terraform files |
| CHECKLIST-005_step04_pipeline_file_pushed.md | Checklist — Step 4 marked Done |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_170200_tdd_008_how_to_push_pipeline_file | 2026-06-03 | Dev DevOps Agent | Initial creation — azure-pipelines.yml pushed and fully documented |
