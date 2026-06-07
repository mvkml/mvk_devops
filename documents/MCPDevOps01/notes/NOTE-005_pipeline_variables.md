# NOTE-005 — Pipeline Variables: group + inline
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — `001_RG_MCPDevOps01.yml`

---

## The Configuration

```yaml
variables:
  - group: terraform-secret-vars
  - name: TF_WORKING_DIR
    value: '$(System.DefaultWorkingDirectory)/terraform'
  - name: TF_VERSION
    value: '1.7.5'
```

---

## Two Types of Variables Used Here

### 1. Variable Group — `terraform-secret-vars`

```yaml
- group: terraform-secret-vars
```

Links to an **Azure DevOps Variable Group** (Library → Variable Groups).  
This group holds secrets that must not be stored in the YAML file:

| Variable | Purpose |
|----------|---------|
| `ARM_CLIENT_ID` | Service Principal App ID |
| `ARM_CLIENT_SECRET` | Service Principal secret (marked secret in ADO) |
| `ARM_TENANT_ID` | Azure Tenant ID |
| `ARM_SUBSCRIPTION_ID` | Azure Subscription ID |

These are injected into the pipeline at runtime — never visible in logs or YAML.

**Where to manage:** Azure DevOps → Pipelines → Library → `terraform-secret-vars`

---

### 2. Inline Variables — `TF_WORKING_DIR` and `TF_VERSION`

```yaml
- name: TF_WORKING_DIR
  value: '$(System.DefaultWorkingDirectory)/terraform'
- name: TF_VERSION
  value: '1.7.5'
```

Plain values stored directly in the YAML — safe because they contain no secrets.

| Variable | Value | Purpose |
|----------|-------|---------|
| `TF_WORKING_DIR` | `$(System.DefaultWorkingDirectory)/terraform` | Path where Terraform files are on the agent |
| `TF_VERSION` | `1.7.5` | Terraform version to install on the agent |

---

## What is `$(System.DefaultWorkingDirectory)`?

A built-in Azure DevOps variable — resolves to the folder where the repo is checked out on the agent.

On VIDHYA it will be something like:
```
C:\azagent\A1\_work\1\s
```

So `TF_WORKING_DIR` becomes:
```
C:\azagent\A1\_work\1\s\terraform
```

This is the folder where `main.tf`, `variables.tf`, and `outputs.tf` live in the repo.

---

## How Variables Are Used in the Pipeline

```yaml
- task: TerraformInstaller@1
  inputs:
    terraformVersion: '$(TF_VERSION)'       # → 1.7.5

- task: TerraformTaskV4@4
  inputs:
    workingDirectory: '$(TF_WORKING_DIR)'   # → checked-out repo /terraform

- task: TerraformTaskV4@4
  inputs:
    commandOptions: >
      -var="client_id=$(ARM_CLIENT_ID)"           # from variable group
      -var="client_secret=$(ARM_CLIENT_SECRET)"   # from variable group (secret)
```

---

## Rule: What Goes Where

| Type | Store in |
|------|---------|
| Secrets (client_secret, PAT, keys) | Variable Group (marked secret) |
| Paths, versions, non-sensitive config | Inline in YAML |
| Never | Hardcoded in YAML or committed to repo |
