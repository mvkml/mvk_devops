# Technical Design Document — TDD-004
# Repository-01 : MCPDevOps — Setup Steps & Pipeline Design
# Project : MCPDevOps
# Version : 20260603_130000_tdd_004_repository_and_pipeline_steps
# Author  : Dev DevOps Agent
# Date    : 2026-06-03
# Status  : Active

---

## Purpose

This document explains — step by step — everything that needs to happen
to create the MCPDevOps repository and run a CI/CD pipeline that
creates the Azure Resource Group `rg-mcp-dev` using Terraform.

Read this document fully before implementation begins.

---

## Our Goal (One Line)

> Push Terraform code → Pipeline runs → Resource Group `rg-mcp-dev`
> created in Azure (Central India)

---

## Full Step List — In Order

| Step | What to Do | Where | Status |
|------|-----------|-------|--------|
| 1 | Create Repository `MCPDevOps` in Azure DevOps | Azure DevOps → Repos | Pending |
| 2 | Create folder structure inside the repo | Inside MCPDevOps repo | Pending |
| 3 | Push Terraform files into the repo | Inside MCPDevOps repo | Pending |
| 4 | Create Variable Group `terraform-secret-vars` | Azure DevOps → Library | Pending |
| 5 | Create Service Connection `azure-sc-terraform` | Azure DevOps → Project Settings | Pending |
| 6 | Create Build Pipeline (CI) | Azure DevOps → Pipelines | Pending |
| 7 | Create Release Pipeline (CD) | Azure DevOps → Pipelines → Releases | Pending |
| 8 | Run the pipeline end-to-end | Azure DevOps | Pending |
| 9 | Verify Resource Group in Azure Portal | Azure Portal | Pending |

---

## Step 1 — Create Repository MCPDevOps

### What It Is
A Git repository inside Azure DevOps where all code lives.
Nothing can be built or deployed without this.

### Details
| Setting | Value |
|---------|-------|
| Repository Name | `MCPDevOps` |
| Organisation | `mvishnukiran05` |
| Project | `Master Control Program` |
| Type | Git |

### How It Is Created
PowerShell REST API call — no browser needed.

```
POST https://dev.azure.com/mvishnukiran05/Master Control Program/_apis/git/repositories?api-version=7.0
Body: { "name": "MCPDevOps" }
```

---

## Step 2 — Folder Structure Inside the Repo

### What Goes Where

```
MCPDevOps/                          ← Root of repository
│
├── terraform/                      ← All Terraform files
│   ├── main.tf                     ← Creates rg-mcp-dev resource group
│   ├── variables.tf                ← Defines ARM credential variables
│   ├── outputs.tf                  ← Outputs: RG name, location, ID
│   └── terraform.tfvars            ← Non-sensitive default values
│
└── pipelines/                      ← Pipeline definition files
    └── azure-pipelines.yml         ← Build Pipeline (CI) definition
```

### Why This Structure
- `terraform/` keeps infrastructure code separate from pipeline config
- `pipelines/` holds the YAML that defines what the Build Pipeline does
- This is the standard pattern for Terraform + Azure DevOps projects

---

## Step 3 — Terraform Files (What They Do)

### main.tf
```hcl
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~>3.0" }
  }
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "samcpterraformstate"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}

provider "azurerm" { features {} }

resource "azurerm_resource_group" "mcp_rg" {
  name     = var.resource_group_name    # rg-mcp-dev
  location = var.location               # Central India
}
```

### variables.tf
Defines 4 ARM secret variables (values come from Variable Group at runtime):
- `ARM_CLIENT_ID`
- `ARM_CLIENT_SECRET`
- `ARM_TENANT_ID`
- `ARM_SUBSCRIPTION_ID`

### outputs.tf
After Terraform apply succeeds, outputs:
- Resource Group Name
- Resource Group Location
- Resource Group ID

---

## Step 4 — Variable Group

### What It Is
A secure key-value store inside Azure DevOps Library.
Pipelines read from it at runtime — secrets are encrypted and masked in logs.

### Our Variable Group: `terraform-secret-vars`

| Variable | Type | Value |
|----------|------|-------|
| `ARM_CLIENT_ID` | Plain | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| `ARM_CLIENT_SECRET` | **Secret** | (encrypted — never displayed) |
| `ARM_TENANT_ID` | Plain | `d4bedd23-f252-4975-8312-b195d1954be3` |
| `ARM_SUBSCRIPTION_ID` | Plain | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |

### How It Is Created
PowerShell REST API call — one script, under 10 seconds.

---

## Step 5 — Service Connection

### What It Is
A trusted link between Azure DevOps and your Azure subscription.
The Build and Release pipelines use this to authenticate to Azure.

### Details
| Setting | Value |
|---------|-------|
| Name | `azure-sc-terraform` |
| Type | Azure Resource Manager |
| Auth Method | Service Principal (uses ARM_CLIENT_ID + ARM_CLIENT_SECRET) |
| Subscription | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |

---

## Step 6 — Build Pipeline (CI)

### What It Does
Runs automatically when code is pushed to the `main` branch.
It does NOT create any Azure resources — it only validates and plans.

### Stages in Order

```
┌─────────────────────────────────────────────────────────┐
│                    BUILD PIPELINE (CI)                  │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  Trigger: git push to main branch                       │
│                                                         │
│  Stage: TerraformPlan                                   │
│  ┌───────────────────────────────────────────────────┐  │
│  │ 1. Install Terraform 1.7.5                        │  │
│  │ 2. terraform init  → connects to remote state     │  │
│  │ 3. terraform validate → checks code is correct    │  │
│  │ 4. terraform plan  → shows what WILL be created   │  │
│  │ 5. Publish plan as artifact (tfplan file)         │  │
│  └───────────────────────────────────────────────────┘  │
│                                                         │
│  Result: tfplan artifact saved — nothing created yet    │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### Pipeline File Location
```
MCPDevOps/pipelines/azure-pipelines.yml
```

### Pipeline File Content Summary
```yaml
trigger:
  branches:
    include: [ main ]
  paths:
    include: [ terraform/** ]

variables:
  - group: terraform-secret-vars      # reads ARM secrets

stages:
  - stage: TerraformPlan
    jobs:
      - job: Plan
        steps:
          - task: TerraformInstaller@1
          - task: TerraformTaskV4@4      # init
          - task: TerraformTaskV4@4      # validate
          - task: TerraformTaskV4@4      # plan
          - task: PublishBuildArtifacts  # saves tfplan
```

---

## Step 7 — Release Pipeline (CD)

### What It Does
Takes the plan artifact from the Build Pipeline and applies it.
This is where the Resource Group actually gets created in Azure.

### Stages in Order

```
┌─────────────────────────────────────────────────────────┐
│                   RELEASE PIPELINE (CD)                 │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  Trigger: Build Pipeline completes successfully         │
│                                                         │
│  Stage: ManualApproval                                  │
│  ┌───────────────────────────────────────────────────┐  │
│  │  A human must click APPROVE in Azure DevOps UI    │  │
│  │  (prevents accidental deployment)                 │  │
│  └───────────────────────────────────────────────────┘  │
│                           ↓ (only if approved)          │
│  Stage: TerraformApply                                  │
│  ┌───────────────────────────────────────────────────┐  │
│  │ 1. Download tfplan artifact from Build Pipeline   │  │
│  │ 2. terraform apply tfplan                         │  │
│  │    → Creates rg-mcp-dev in Azure (Central India)  │  │
│  └───────────────────────────────────────────────────┘  │
│                                                         │
│  Result: rg-mcp-dev visible in Azure Portal             │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## Step 8 — End-to-End Flow (Complete Picture)

```
Developer pushes code to MCPDevOps/main
              │
              ▼
    ┌─────────────────┐
    │  Build Pipeline │  terraform init → validate → plan → artifact
    └────────┬────────┘
             │ artifact (tfplan)
             ▼
    ┌─────────────────┐
    │  Manual Approve │  Human clicks Approve in Azure DevOps
    └────────┬────────┘
             │ approved
             ▼
    ┌──────────────────┐
    │ Release Pipeline │  terraform apply
    └────────┬─────────┘
             │
             ▼
    rg-mcp-dev created in Azure (Central India)
```

---

## Step 9 — Verification

After the Release Pipeline completes, verify using:

```powershell
az login --service-principal `
   --username 5e06c8aa-def6-447e-a3dd-3505aea30251 `
   --password $secret `
   --tenant d4bedd23-f252-4975-8312-b195d1954be3

az group show --name rg-mcp-dev
```

Expected output:
```json
{
  "location": "centralindia",
  "name": "rg-mcp-dev",
  "properties": { "provisioningState": "Succeeded" }
}
```

---

## Build Pipeline vs Release Pipeline — Decision Summary

| Question | Answer |
|---------|--------|
| Can Build Pipeline alone create the resource group? | Yes — if we add apply stage to it |
| Why use Release Pipeline separately? | Manual approval gate before apply |
| Which approach are we using? | Both — Build (plan) + Release (apply with approval) |
| Why? | Real-world enterprise pattern + you want to understand both |

---

## Related Documents

| Document | Purpose |
|---------|---------|
| TDD-001_azure_devops_pat_and_secrets_setup.md | PAT + Secret overview |
| TDD-002_azure_devops_pat_connection.md | PAT verified |
| TDD-003_arm_secret_and_variable_group_setup.md | ARM Secret + Variable Group design |
| TDD-005 (upcoming) | Azure Storage Account for Terraform remote state |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_130000_tdd_004_repository_and_pipeline_steps | 2026-06-03 | Dev DevOps Agent | Initial creation — full step list and pipeline design documented |
