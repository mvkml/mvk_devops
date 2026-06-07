# NOTE-009 — TerraformTaskV4@4 — validate command
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — Terraform Validate step

---

## The Task

```yaml
- task: TerraformTaskV4@4
  displayName: 'Terraform Validate'
  inputs:
    provider: 'azurerm'
    command: 'validate'
    workingDirectory: '$(TF_WORKING_DIR)'
    environmentServiceNameAzureRM: 'azure-sc-terraform'
```

---

## What `terraform validate` Does

Checks that all `.tf` files in the working directory are **syntactically correct and internally consistent**.

| Checks | Examples |
|--------|---------|
| Valid HCL syntax | Missing braces, typos in keywords |
| All required arguments present | Resource block missing `name` or `location` |
| Variable references valid | Using `var.x` where `x` is not declared in `variables.tf` |
| Output references valid | Output referencing a resource that does not exist in config |

---

## What `terraform validate` Does NOT Do

| Does NOT check | Why |
|----------------|-----|
| Whether resources exist in Azure | No Azure API call is made |
| Whether variable values are correct | Only checks variables are declared, not their values |
| Whether the state file is correct | Does not read state |
| Network connectivity | Fully offline check |

This means validate can pass even if `terraform plan` later fails due to wrong credentials
or an Azure resource name conflict.

---

## Inputs Explained

| Input | Value | Purpose |
|-------|-------|---------|
| `provider` | `azurerm` | Tells the task which provider plugin is expected |
| `command` | `validate` | Runs `terraform validate` |
| `workingDirectory` | `$(TF_WORKING_DIR)` | Folder containing the `.tf` files |
| `environmentServiceNameAzureRM` | `azure-sc-terraform` | Azure service connection |

### Why is `environmentServiceNameAzureRM` needed for validate?

`terraform validate` does not connect to Azure — it is a pure local check.  
However, `TerraformTaskV4@4` requires this input to be set regardless of the command,
because the task definition marks it as required. The service connection is not actually
used during validate — it is a task design constraint, not a functional requirement.

---

## Position in the Pipeline

```
TerraformInstaller  →  terraform init  →  terraform validate  →  terraform plan
```

Validate runs **after init** (providers must be downloaded first) and **before plan**
(catches config errors cheaply before making any Azure API calls).

---

## Validate vs Plan — When to Use Which

| | `validate` | `plan` |
|---|---|---|
| Speed | Very fast (seconds) | Slower (Azure API calls) |
| Azure credentials needed | No | Yes |
| Catches syntax errors | Yes | Yes |
| Catches Azure resource conflicts | No | Yes |
| Costs pipeline minutes | Minimal | More |

Run validate first — it is a cheap early gate. If validate fails, no point running plan.

---

## Common Validate Errors

```
Error: Missing required argument
  The argument "location" is required, but no definition was found.

Error: Reference to undeclared input variable
  A variable named "env" was referenced but not declared in variables.tf.

Error: Invalid expression
  Expected the start of an expression, but found an invalid expression token.
```

All of these are caught without touching Azure.
