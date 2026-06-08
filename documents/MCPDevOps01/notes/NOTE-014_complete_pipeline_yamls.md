---
name: NOTE-014_complete_pipeline_yamls
description: Complete correct YAML for both MCPDevOps01 pipelines — CI plan pipeline and destroy pipeline with all fixes applied
metadata:
  type: project
---

# NOTE-014 — Complete Pipeline YAMLs (MCPDevOps01)
**Date:** 2026-06-08  
**Context:** Final correct YAML for both pipelines after all fixes applied (including [[NOTE-013_init_backendType_local_fix]])

---

## Pipeline 1 — `001_RG_MCPDevOps01.yml` (CI — Plan)

**Repo path:** `pipelines/001_RG_MCPDevOps01.yml`  
**ADO folder:** `MCPDevOps01\001_Rg`  
**Trigger:** Auto on push to `main` when `terraform/**` files change

```yaml
# -----------------------------------------------
# Azure DevOps Build Pipeline (CI)
# Project   : Master Control Program
# Repo      : MCPDevOps01
# Pipeline  : 001_RG_MCPDevOps01
# Purpose   : terraform init + validate + plan
#             Publishes plan artifact for Release
# -----------------------------------------------

trigger:
  branches:
    include:
      - main
  paths:
    include:
      - terraform/**

pool:
  name: 'MCP_VISH'

variables:
  - group: terraform-secret-vars
  - name: TF_WORKING_DIR
    value: '$(System.DefaultWorkingDirectory)/terraform'
  - name: TF_VERSION
    value: '1.7.5'

stages:

- stage: TerraformPlan
  displayName: 'Terraform Plan (CI)'
  jobs:
  - job: TerraformPlanJob
    displayName: 'Init, Validate & Plan'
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
        backendType: 'local'              # fix: prevents backendServiceArm error

    - task: TerraformTaskV4@4
      displayName: 'Terraform Validate'
      inputs:
        provider: 'azurerm'
        command: 'validate'
        workingDirectory: '$(TF_WORKING_DIR)'
        environmentServiceNameAzureRM: 'azure-sc-terraform'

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

    - task: PublishBuildArtifacts@1
      displayName: 'Publish Terraform Plan Artifact'
      inputs:
        PathtoPublish: '$(TF_WORKING_DIR)'
        ArtifactName: 'terraform-plan'
        publishLocation: 'Container'
```

---

## Pipeline 2 — `002_RG_MCPDevOps01_Destroy.yml` (Destroy — Manual Only)

**Repo path:** `pipelines/002_RG_MCPDevOps01_Destroy.yml`  
**ADO folder:** `MCPDevOps01\001_Rg`  
**Trigger:** `trigger: none` — manual run only, NEVER auto

```yaml
# -----------------------------------------------
# Azure DevOps Destroy Pipeline
# Project   : Master Control Program
# Repo      : MCPDevOps01
# Pipeline  : 002_RG_MCPDevOps01_Destroy
# Purpose   : terraform destroy — removes all managed resources
# WARNING   : This is irreversible. Run manually only.
# -----------------------------------------------

trigger: none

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
        backendType: 'local'              # fix: prevents backendServiceArm error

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

## Side-by-Side Comparison

| | `001_RG_MCPDevOps01.yml` | `002_RG_MCPDevOps01_Destroy.yml` |
|---|---|---|
| `trigger:` | branches + paths (CI auto) | `trigger: none` (manual only) |
| Steps | Install → Init → Validate → Plan → Publish | Install → Init → Destroy |
| `backendType:` | `local` on init task | `local` on init task |
| `environmentServiceNameAzureRM:` | On validate + plan tasks | On destroy task |
| Purpose | Safe — plans only, no changes | Dangerous — deletes all resources |

---

## Fixes Applied in These YAMLs

| Fix | Applied to | Note |
|-----|-----------|------|
| `backendType: 'local'` on init | Both pipelines | [[NOTE-013_init_backendType_local_fix]] |
| `environmentServiceNameAzureRM` on validate | Pipeline 001 | [[NOTE-009_terraform_validate_task]] |
| `trigger: none` on destroy | Pipeline 002 | [[Destroy_terraform_destroy_pipeline]] |

---

## Local Staged File Location

Both files staged at:
```
C:\git\102_cicd\devops\documents\MCPDevOps01\repo-files\pipelines\
  001_RG_MCPDevOps01.yml
  002_RG_MCPDevOps01_Destroy.yml     ← create this file if not yet present
```
