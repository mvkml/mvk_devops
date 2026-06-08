---
name: NOTE-017_corrected_init_pipeline_yaml
description: Complete corrected YAML for 001_RG_MCPDevOps01_Init pipeline — script init replaces TerraformTaskV4 init
metadata:
  type: project
---

# NOTE-017 — Corrected YAML: `002_Pipeline_RG_MCPDevOps01_Init.yml`
**Date:** 2026-06-08  
**Context:** Final working YAML after fix — see [[NOTE-016_terraform_init_script_vs_task]] for why

---

## File Details

| Property | Value |
|----------|-------|
| Repo | MCPDevOps01 |
| File path in repo | `/pipelines/002_Pipeline_RG_MCPDevOps01_Init.yml` |
| Pipeline name in ADO | `001_RG_MCPDevOps01_Init` |
| ADO folder | `MCPDevOps01\001_Rg` |

---

## Complete Corrected YAML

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

    # -----------------------------------------------
    # CHANGE HERE — script step, NOT TerraformTaskV4
    # TerraformTaskV4@4 v4.241.36 ignores backendType: 'local'
    # and still demands backendServiceArm — must be bypassed.
    # See: NOTE-016_terraform_init_script_vs_task.md
    # -----------------------------------------------
    - script: terraform init
      displayName: 'Terraform Init'
      workingDirectory: '$(TF_WORKING_DIR)'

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

## What Changed vs Previous Version

| Step | Before | After |
|------|--------|-------|
| Terraform Init | `TerraformTaskV4@4` with `command: init` + `backendType: 'local'` | `script: terraform init` |
| Terraform Validate | `TerraformTaskV4@4` | unchanged |
| Terraform Plan | `TerraformTaskV4@4` | unchanged |
| Publish Artifact | `PublishBuildArtifacts@1` | unchanged |
