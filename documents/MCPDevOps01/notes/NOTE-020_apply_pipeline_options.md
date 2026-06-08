---
name: NOTE-020_apply_pipeline_options
description: Options for creating an Apply pipeline — Classic Release Pipeline vs Multi-stage YAML
metadata:
  type: project
---

# NOTE-020 — Apply Pipeline: Classic Release vs Multi-stage YAML
**Date:** 2026-06-08  
**Context:** `001_RG_MCPDevOps01_Init` only runs plan — resource group not created; apply pipeline needed

---

## Why Resource Group Is Not Created

The current pipeline `003_Pipeline_RG_MCPDevOps01_init.yml` is **plan-only**:

```
terraform init → terraform validate → terraform plan → publish artifact
```

`terraform plan` does NOT create resources — it only shows what WOULD be created.  
The resource group will only exist after `terraform apply` runs.

| Item | Status |
|------|--------|
| Pipeline runs | Init, Validate, Plan — all succeed |
| Plan artifact | Published (`terraform-plan`) |
| Resource group in Azure | NOT created — no apply step |
| Apply pipeline | Does not exist yet |

---

## Two Options for Apply Pipeline

### Option 1 — Classic Release Pipeline (UI-based, legacy)

```
Build Pipeline (CI)                 Release Pipeline (CD)
────────────────────────            ──────────────────────────────────
terraform init                      Download artifact (terraform-plan)
terraform validate       ──────►    [Manual Approval Gate]
terraform plan                      terraform apply tfplan
publish artifact ─────────────►
```

- Release pipeline is created in ADO classic UI (Releases section)
- Consumes the `terraform-plan` artifact from the build pipeline
- Manual approval gate added before apply step
- NOT YAML — configured in ADO UI

---

### Option 2 — Multi-stage YAML Pipeline (modern, recommended)

Add a second stage to the existing pipeline YAML:

```yaml
stages:

# ── Stage 1: existing ──────────────────────────────────────────────
- stage: TerraformPlan
  displayName: 'Terraform Plan (CI)'
  jobs:
  - job: TerraformPlanJob
    steps:
    # ... existing init, validate, plan, publish steps ...

# ── Stage 2: new ───────────────────────────────────────────────────
- stage: TerraformApply
  displayName: 'Terraform Apply (CD)'
  dependsOn: TerraformPlan
  condition: succeeded()
  jobs:
  - deployment: ApplyJob
    displayName: 'Apply Terraform Plan'
    environment: 'terraform-apply'       # approval gate configured here in ADO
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
              environmentServiceNameAzureRM: 'azure-sc-terraform'
```

- Everything stays in one YAML file — consistent with existing approach
- `environment: 'terraform-apply'` in ADO provides the manual approval gate
- Environment must be created in ADO: Project Settings → Environments → New → `terraform-apply`
- Add approver to environment — pipeline pauses at apply stage until approved

---

## Comparison

| | Classic Release Pipeline | Multi-stage YAML |
|---|---|---|
| Style | UI-based (classic ADO) | YAML (modern) |
| Location | ADO Releases section | Same YAML file as plan |
| Approval gate | Built-in UI | Via `environment:` in ADO |
| Audit trail | Yes | Yes |
| Version control | No — UI only | Yes — in git |
| Consistency | Different from existing setup | Consistent with existing YAML pipelines |
| Recommended for this project | No | **Yes** |

---

## Recommended Approach

**Multi-stage YAML** — reason: all existing pipelines in MCPDevOps01 are YAML-based.  
Keeping apply in YAML means the full pipeline (plan + apply) is version-controlled in git.

---

## Prerequisites for Multi-stage YAML Apply

Before creating the apply stage:

1. **Create ADO Environment:** ADO UI → Environments → New → name: `terraform-apply`
2. **Add approval:** Environment → Approvals and checks → Approvals → add approver
3. **Update YAML file** in MCPDevOps01 repo to add the apply stage

---

## Next Step

Create `004_Pipeline_RG_MCPDevOps01_apply.yml` (or add Stage 2 to existing file)  
and register it in ADO as pipeline `002_RG_MCPDevOps01_Apply`.

---

## Related Notes

- [[NOTE-019_pipeline_001_init_success]] — plan pipeline working, artifact published
- [[NOTE-018_state_drift_manual_delete]] — state drift from manual delete; apply will self-heal
- [[NOTE-016_terraform_init_script_vs_task]] — use `script: terraform init` for local backend
