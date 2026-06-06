# Topic: Variable Groups in Azure DevOps
**Category:** Azure DevOps Pipelines  
**Encountered in:** Step 6 — Created `terraform-secret-vars`

---

## What is a Variable Group?

A **Variable Group** is a named collection of key-value pairs stored in Azure DevOps. Pipelines reference the group by name and Azure DevOps injects the variables at runtime as environment variables.

Think of it as a shared `.env` file that lives in Azure DevOps instead of on disk.

---

## Why Variable Groups Instead of Hardcoding in YAML?

| Approach | Problem |
|----------|---------|
| Hardcode in azure-pipelines.yml | Secrets visible in Git repository — security violation |
| Pipeline variables (per-pipeline) | Must be re-entered for every pipeline — not shared |
| **Variable Group** | Defined once, shared across multiple pipelines |

For this project: both MCPBootstrap and MCPDevOps pipelines need the same 4 ARM credentials. Variable Group created once, used by both.

---

## isSecret: true vs false

| Setting | Behavior |
|---------|---------|
| `isSecret: false` | Value visible in Azure DevOps UI and pipeline logs |
| `isSecret: true` | Value encrypted at rest, **never shown again** in UI, masked in logs as `***` |

Once a secret variable is saved, **you cannot retrieve the value** — only overwrite it. This is by design.

In `terraform-secret-vars`:
- `ARM_CLIENT_SECRET` → `isSecret: true` (encrypted)
- All other ARM variables → `isSecret: false` (safe to show — they are IDs, not passwords)

---

## How a Pipeline Uses a Variable Group

In `azure-pipelines.yml`:

```yaml
variables:
  - group: terraform-secret-vars
```

At runtime, Azure DevOps injects all variables from the group as environment variables:
- `ARM_CLIENT_ID`
- `ARM_CLIENT_SECRET`
- `ARM_TENANT_ID`
- `ARM_SUBSCRIPTION_ID`

The `azurerm` Terraform provider reads `ARM_*` environment variables automatically — no `-var` flags needed.

---

## REST API Pattern (How We Created It)

```
POST https://dev.azure.com/{org}/_apis/distributedtask/variablegroups?api-version=7.0
```

Key body fields:
```json
{
  "name": "terraform-secret-vars",
  "type": "Vsts",
  "variables": {
    "ARM_CLIENT_SECRET": { "value": "...", "isSecret": true },
    "ARM_CLIENT_ID":     { "value": "...", "isSecret": false }
  },
  "variableGroupProjectReferences": [
    { "projectReference": { "id": "...", "name": "..." }, "name": "terraform-secret-vars" }
  ]
}
```

`variableGroupProjectReferences` links the group to the project — required for pipelines in that project to access it.

---

## Variable Group vs Azure Key Vault

| Variable Group (Vsts type) | Key Vault-linked Variable Group |
|---------------------------|--------------------------------|
| Secrets stored in Azure DevOps | Secrets stored in Azure Key Vault |
| Simple setup | Requires Key Vault + managed identity |
| Good for small teams | Good for enterprise / compliance requirements |
| **Used in this project** | Future enhancement if compliance requires it |
