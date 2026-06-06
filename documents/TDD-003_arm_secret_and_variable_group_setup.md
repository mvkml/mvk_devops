# Technical Design Document — TDD-003
# ARM Client Secret & Azure DevOps Variable Group Setup
# Project : MCPDevOps
# Version : 20260603_120000_tdd_003_arm_secret_and_variable_group_setup
# Author  : Dev DevOps Agent
# Date    : 2026-06-03
# Status  : Active

---

## Purpose

This document explains:
- What ARM credentials are and why they are needed
- How the ARM Client Secret is handled securely
- How the Azure DevOps Variable Group `terraform-secret-vars` is created via PowerShell
- How Terraform uses these secrets during pipeline execution

This is a reference document. Keep it for future understanding.

---

## 1. What Are ARM Credentials?

ARM = Azure Resource Manager — the control plane for all Azure resources.

To allow Terraform (running inside an Azure DevOps pipeline) to create Azure resources,
it must authenticate to Azure as a **Service Principal**.

A Service Principal is like a service account — it has a Client ID and a Client Secret,
exactly like a username and password.

### The 4 ARM Credentials Required by Terraform:

| Variable | Purpose |
|----------|---------|
| `ARM_CLIENT_ID` | Identifies the Service Principal (like a username) |
| `ARM_CLIENT_SECRET` | Proves the identity (like a password) — must never be exposed |
| `ARM_TENANT_ID` | Identifies the Azure Active Directory tenant |
| `ARM_SUBSCRIPTION_ID` | Identifies the Azure subscription to deploy into |

---

## 2. Our ARM Credential Values

| Variable | Value |
|----------|-------|
| `ARM_CLIENT_ID` | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| `ARM_CLIENT_SECRET` | **Secret — stored only in Azure DevOps Variable Group** |
| `ARM_TENANT_ID` | `d4bedd23-f252-4975-8312-b195d1954be3` |
| `ARM_SUBSCRIPTION_ID` | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |

> **Rule:** ARM_CLIENT_SECRET is never written to any file, script, or git repository.
> It is stored only as a Secret variable inside the Azure DevOps Variable Group.

---

## 3. What is an Azure DevOps Variable Group?

A Variable Group is a secure store inside Azure DevOps Library.
It holds key-value pairs that pipelines can read at runtime.

Secret variables are:
- Encrypted at rest by Azure DevOps
- Masked in all pipeline logs (shown as `***`)
- Never visible after they are saved — not even to admins

### Our Variable Group:

| Setting | Value |
|---------|-------|
| Name | `terraform-secret-vars` |
| Location | Azure DevOps → Pipelines → Library |
| Linked To | CI Build Pipeline + CD Release Pipeline |

### Variables Inside the Group:

| Variable Name | Type | Value |
|--------------|------|-------|
| `ARM_CLIENT_ID` | Plain | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| `ARM_CLIENT_SECRET` | **Secret** | (encrypted, never displayed) |
| `ARM_TENANT_ID` | Plain | `d4bedd23-f252-4975-8312-b195d1954be3` |
| `ARM_SUBSCRIPTION_ID` | Plain | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |

---

## 4. How the Variable Group Is Created (PowerShell)

The Variable Group is created using the Azure DevOps REST API.
No manual browser steps required.

### API Endpoint:
```
POST https://dev.azure.com/{org}/{project}/_apis/distributedtask/variablegroups?api-version=7.0
```

### Request Body Structure:
```json
{
  "name": "terraform-secret-vars",
  "type": "Vsts",
  "variables": {
    "ARM_CLIENT_ID":       { "value": "5e06c8aa-...", "isSecret": false },
    "ARM_CLIENT_SECRET":   { "value": "NHB8Q~...",   "isSecret": true  },
    "ARM_TENANT_ID":       { "value": "d4bedd23-...", "isSecret": false },
    "ARM_SUBSCRIPTION_ID": { "value": "ce658dab-...", "isSecret": false }
  }
}
```

### PowerShell Execution Pattern:
```powershell
# Credentials are passed as PowerShell variables — never hardcoded in file
$PAT    = "your-pat-here"           # provided at runtime only
$Secret = "your-arm-secret-here"    # provided at runtime only

$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

$body = @{
    name      = "terraform-secret-vars"
    type      = "Vsts"
    variables = @{
        ARM_CLIENT_ID       = @{ value = "5e06c8aa-def6-447e-a3dd-3505aea30251"; isSecret = $false }
        ARM_CLIENT_SECRET   = @{ value = $Secret; isSecret = $true }
        ARM_TENANT_ID       = @{ value = "d4bedd23-f252-4975-8312-b195d1954be3"; isSecret = $false }
        ARM_SUBSCRIPTION_ID = @{ value = "ce658dab-cae6-43c7-aa43-3f8c2ea7f68f"; isSecret = $false }
    }
} | ConvertTo-Json -Depth 5

$url = "https://dev.azure.com/mvishnukiran05/Master Control Program/_apis/distributedtask/variablegroups?api-version=7.0"
Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body
```

---

## 5. How Terraform Uses These Variables

Inside the CI pipeline (`azure-pipelines.yml`), the variable group is linked
and its values become environment variables available to Terraform tasks.

```yaml
variables:
  - group: terraform-secret-vars    # links the Variable Group

steps:
  - task: TerraformTaskV4
    env:
      ARM_CLIENT_ID:       $(ARM_CLIENT_ID)
      ARM_CLIENT_SECRET:   $(ARM_CLIENT_SECRET)
      ARM_TENANT_ID:       $(ARM_TENANT_ID)
      ARM_SUBSCRIPTION_ID: $(ARM_SUBSCRIPTION_ID)
```

Terraform reads these as environment variables automatically — no need to
pass them as `-var` flags.

---

## 6. Security Rules

| Rule | Reason |
|------|--------|
| ARM_CLIENT_SECRET stored as Secret type in Variable Group | Encrypted at rest, masked in logs |
| ARM_CLIENT_SECRET never written to any file | Prevents git history leakage |
| Secret variables masked in pipeline logs | Shows `***` instead of actual value |
| Client Secret rotated if exposed | Go to Azure Portal → App Registrations → Certificates & Secrets → Delete old → Add new |
| Variable Group accessible only to authorized pipelines | Controlled via Library permissions |

---

## 7. How to Rotate the ARM Client Secret

If the secret is ever exposed:

1. Go to: `https://portal.azure.com`
2. Navigate to: **App Registrations** → find `5e06c8aa-def6-447e-a3dd-3505aea30251`
3. Click: **Certificates & Secrets** → **Client Secrets**
4. Delete the old secret → click **+ New client secret**
5. Copy the new **Value**
6. Update the Variable Group via PowerShell or Azure DevOps UI
7. The pipeline will automatically use the new value on next run

---

## 8. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-001_azure_devops_pat_and_secrets_setup.md | PAT + ARM Secret overview |
| TDD-002_azure_devops_pat_connection.md | PAT authentication & connection verification |
| TDD-004 (upcoming) | Azure Storage Account for Terraform remote state |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_120000_tdd_003_arm_secret_and_variable_group_setup | 2026-06-03 | Dev DevOps Agent | Initial creation — ARM Secret received, Variable Group design documented |
