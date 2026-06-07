# NOTE-010 — TerraformTaskV4@4 — apply command
**Date:** 2026-06-08  
**Context:** Bootstrap pipeline — Terraform Apply step

---

## The Task

```yaml
- task: TerraformTaskV4@4
  displayName: 'Terraform Apply - Create Bootstrap Resources'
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

---

## What `terraform apply` Does

Reads the current state and the Terraform config, then **creates, updates, or destroys**
Azure resources to make reality match what is declared in the `.tf` files.

```
.tf files (desired state)  +  terraform.tfstate (current known state)
         ↓
    terraform apply
         ↓
    Azure API calls → resources created / updated / deleted
         ↓
    terraform.tfstate updated with new reality
```

---

## `commandOptions` Explained

### `-auto-approve`

```
-auto-approve
```

Skips the interactive confirmation prompt that Terraform shows before making changes:

```
Do you want to perform these actions?
  Terraform will perform the following actions:
  ...
  Enter a value: yes     ← this prompt is skipped with -auto-approve
```

**Why needed in a pipeline:** Pipelines have no interactive terminal. Without `-auto-approve`,
the pipeline would hang forever waiting for input that can never come.

**Risk:** Changes are applied immediately with no human review at apply time.
This is why `terraform plan` is run first — the plan is the review step.

---

### `-var` flags

```
-var="client_id=$(ARM_CLIENT_ID)"
-var="client_secret=$(ARM_CLIENT_SECRET)"
-var="tenant_id=$(ARM_TENANT_ID)"
-var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
```

Passes Azure credentials at runtime from the `terraform-secret-vars` variable group.
These map directly to `variable` blocks declared in `variables.tf`.

The values are **never stored in files** — they flow from Azure DevOps Library
→ pipeline environment → `terraform apply` arguments → Azure API authentication.

---

## `>` (YAML Block Scalar) in `commandOptions`

```yaml
commandOptions: >
  -auto-approve
  -var="client_id=$(ARM_CLIENT_ID)"
  ...
```

The `>` folds multiple lines into a single string with spaces between them.
At runtime this becomes:
```
-auto-approve -var="client_id=..." -var="client_secret=..." -var="tenant_id=..." -var="subscription_id=..."
```

This is purely for readability in the YAML — the result is one long string passed to Terraform.

---

## apply vs plan — Key Difference

| | `plan` | `apply` |
|---|---|---|
| Reads Azure | Yes | Yes |
| Makes changes | No — read only | **Yes — creates/updates/destroys** |
| Updates state file | No | Yes |
| Safe to re-run | Yes | Only if idempotent |
| Needs `-auto-approve` in pipeline | No | **Yes** |

---

## Pipeline Flow — Where apply Sits

```
init → validate → plan → apply
```

Apply is always the last step. In CI-only pipelines (MCPDevOps01), apply is not included —
only plan runs. Apply is reserved for CD (release) pipelines where a human has reviewed
the plan output first.

---

## MCPDevOps01 — Does NOT Have apply

The `001_RG_MCPDevOps01.yml` pipeline runs **init → validate → plan** only.
The plan output is published as an artifact for a release pipeline to consume.

Apply is in the **bootstrap pipeline** only — it runs once to create the
Terraform state storage infrastructure.

---

## Idempotency — Safe to Re-run?

`terraform apply` is **idempotent** when the config has not changed:
- If the resource already exists and matches the config → no change, apply does nothing
- If the resource exists but differs → apply updates it
- If the resource does not exist → apply creates it

Re-running apply on unchanged config is safe.
