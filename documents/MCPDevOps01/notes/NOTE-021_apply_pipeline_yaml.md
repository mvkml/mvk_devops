---
name: NOTE-021_apply_pipeline_yaml
description: Complete YAML for 004_Pipeline_RG_MCPDevOps01_apply.yml — terraform apply stage consuming plan artifact
metadata:
  type: project
---

# NOTE-021 — Pipeline YAML: `004_Pipeline_RG_MCPDevOps01_apply.yml`
**Date:** 2026-06-08  
**Context:** Apply pipeline to create resource group in Azure — consumes plan artifact from `001_RG_MCPDevOps01_Init`

---

## File Details

| Property | Value |
|----------|-------|
| Repo | MCPDevOps01 |
| File path in repo | `/pipelines/004_Pipeline_RG_MCPDevOps01_apply.yml` |
| Pipeline name in ADO | `002_RG_MCPDevOps01_Apply` |
| ADO folder | `MCPDevOps01\001_Rg` |
| Triggered by | Manual run (or after `001_RG_MCPDevOps01_Init` succeeds) |
| Pool | `MCP_VISH` (VIDHYA agent) |
| Approval gate | ADO Environment `terraform-apply` |

---

## Prerequisites (do before running this pipeline)

1. **Create ADO Environment:**
   - ADO UI → Project Settings → Environments → New environment
   - Name: `terraform-apply`
   - Resource: None

2. **Add Approval Gate:**
   - Open `terraform-apply` environment → Approvals and checks → `+` → Approvals
   - Add approver (e.g. your ADO user)
   - Pipeline will pause at apply stage until approved

3. **Create Pipeline in ADO:**
   - Pipelines → New Pipeline → MCPDevOps01 repo → Existing Azure Pipelines YAML
   - Path: `/pipelines/004_Pipeline_RG_MCPDevOps01_apply.yml`
   - Name: `002_RG_MCPDevOps01_Apply`
   - Folder: `MCPDevOps01\001_Rg`

---

## Complete YAML

```yaml
# -----------------------------------------------
# Azure DevOps Release Pipeline (CD)
# Project   : Master Control Program
# Repo      : MCPDevOps01
# Pipeline  : 002_RG_MCPDevOps01_Apply
# Purpose   : terraform apply — creates resource group in Azure
#             Downloads plan artifact from 001_RG_MCPDevOps01_Init
#             Requires manual approval via ADO environment terraform-apply
# -----------------------------------------------

trigger: none   # manual trigger only — do not auto-run on push

pool:
  name: 'MCP_VISH'

variables:
  - group: terraform-secret-vars
  - name: TF_WORKING_DIR
    value: '$(System.DefaultWorkingDirectory)/terraform'
  - name: TF_VERSION
    value: '1.7.5'

resources:
  pipelines:
  - pipeline: TerraformPlanArtifact
    source: '001_RG_MCPDevOps01_Init'   # name of the plan pipeline in ADO
    trigger: none

stages:

# ── Stage 1: Download plan artifact ────────────────────────────────
- stage: DownloadPlan
  displayName: 'Download Terraform Plan Artifact'
  jobs:
  - job: DownloadJob
    displayName: 'Download Plan'
    steps:

    - task: DownloadPipelineArtifact@2
      displayName: 'Download terraform-plan artifact'
      inputs:
        buildType: 'specific'
        project: '$(System.TeamProjectId)'
        definition: '17'                  # pipeline ID of 001_RG_MCPDevOps01_Init
        buildVersionToDownload: 'latest'
        artifactName: 'terraform-plan'
        targetPath: '$(TF_WORKING_DIR)'

# ── Stage 2: Terraform Apply (with approval gate) ──────────────────
- stage: TerraformApply
  displayName: 'Terraform Apply (CD)'
  dependsOn: DownloadPlan
  condition: succeeded()
  jobs:
  - deployment: ApplyJob
    displayName: 'Apply Terraform Plan'
    environment: 'terraform-apply'        # approval gate configured on this environment
    pool:
      name: 'MCP_VISH'
    strategy:
      runOnce:
        deploy:
          steps:

          - task: TerraformInstaller@1
            displayName: 'Install Terraform $(TF_VERSION)'
            inputs:
              terraformVersion: '$(TF_VERSION)'

          # -----------------------------------------------
          # script step — NOT TerraformTaskV4
          # TerraformTaskV4@4 v4.241.36 ignores backendType: 'local'
          # See: NOTE-016_terraform_init_script_vs_task.md
          # -----------------------------------------------
          - script: terraform init
            displayName: 'Terraform Init'
            workingDirectory: '$(TF_WORKING_DIR)'

          - task: TerraformTaskV4@4
            displayName: 'Terraform Apply'
            inputs:
              provider: 'azurerm'
              command: 'apply'
              workingDirectory: '$(TF_WORKING_DIR)'
              commandOptions: >
                -auto-approve
                -var="client_id=$(ARM_CLIENT_ID)"
                -var="client_secret=$(ARM_CLIENT_SECRET)"
                -var="tenant_id=$(ARM_TENANT_ID)"
                -var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
                $(TF_WORKING_DIR)/tfplan
              environmentServiceNameAzureRM: 'azure-sc-terraform'

          - task: PublishBuildArtifacts@1
            displayName: 'Publish Terraform State Artifact'
            inputs:
              PathtoPublish: '$(TF_WORKING_DIR)'
              ArtifactName: 'terraform-state'
              publishLocation: 'Container'
```

---

## How It Works — Step by Step

```
Run 001_RG_MCPDevOps01_Init
  └─ Publishes artifact: terraform-plan
        │
        ▼
Run 002_RG_MCPDevOps01_Apply (manually triggered)
  ├─ Stage 1: Download terraform-plan artifact from latest Init run
  └─ Stage 2: [PAUSES — waiting for manual approval]
        │
        ▼  (approver clicks Approve in ADO)
  ├─ terraform init     (script step — local backend)
  ├─ terraform apply    (TerraformTaskV4 — uses tfplan file)
  └─ Publish terraform-state artifact (updated state file)
```

---

## Key Design Decisions

| Decision | Reason |
|----------|--------|
| `trigger: none` | Apply should never run automatically on git push |
| `environment: terraform-apply` | Provides manual approval gate before infra changes |
| `script: terraform init` | TerraformTaskV4 init broken for local backend (NOTE-016) |
| `TerraformTaskV4` for apply | Apply step works fine with the task |
| Publish state artifact | State file updated after apply — persist it as artifact for next run |
| Pipeline ID `17` in DownloadPipelineArtifact | Hardcoded ID of `001_RG_MCPDevOps01_Init` in ADO |

---

## After Apply Runs

| Item | Expected Result |
|------|----------------|
| Resource group in Azure | Created — `my-resource-group` (or name defined in main.tf) |
| Terraform state file | Updated — reflects new resource group |
| State artifact | Published as `terraform-state` in this run |
| ADO run result | All stages succeeded |

---

## Related Notes

- [[NOTE-020_apply_pipeline_options]] — why multi-stage YAML chosen over classic release pipeline
- [[NOTE-019_pipeline_001_init_success]] — plan pipeline working; artifact available
- [[NOTE-018_state_drift_manual_delete]] — apply will self-heal state drift from manual delete
- [[NOTE-016_terraform_init_script_vs_task]] — why script init is used here
