# Technical Design Document — TDD-002
# Azure DevOps PAT Connection & Authentication
# Project : MCPDevOps
# Version : 20260603_110000_tdd_002_azure_devops_pat_connection
# Author  : Dev DevOps Agent
# Date    : 2026-06-03
# Status  : Active

---

## Purpose

This document explains:
- What a PAT is and how it authenticates to Azure DevOps
- How PowerShell uses a PAT to connect to Azure DevOps REST API
- What was verified during our connection test
- Why this matters for the CI/CD automation pipeline

This is a reference document. Keep it for future understanding.

---

## 1. What is Azure DevOps REST API Authentication?

Azure DevOps exposes everything (repos, pipelines, variable groups, builds)
through a REST API. To use this API from a script, you must prove who you are.

The method we use is **Basic Authentication with a PAT**.

### How Basic Auth with PAT works:

```
Step 1: Take your PAT token
        mcp-pat = "2FLkBzYj..."

Step 2: Prepend a colon to it
        ":2FLkBzYj..."

Step 3: Convert to Base64
        "OjJGTGtCellqWVFI..."

Step 4: Send it as an HTTP Header in every API call
        Authorization: Basic OjJGTGtCellqWVFI...

Step 5: Azure DevOps reads the header, decodes it,
        identifies your account, and grants access.
```

### PowerShell Code That Does This:

```powershell
$PAT         = "your-pat-token-here"
$encodedPAT  = [Convert]::ToBase64String(
                   [Text.Encoding]::ASCII.GetBytes(":$PAT")
               )
$headers     = @{ Authorization = "Basic $encodedPAT" }
```

This `$headers` object is passed in every REST API call we make.

---

## 2. What We Verified

On 2026-06-03, we ran a connection test against the Azure DevOps
organisation `mvishnukiran05` using the PAT `mcp-pat`.

### API Called:
```
GET https://dev.azure.com/mvishnukiran05/_apis/projects?api-version=7.0
```

### Result:
```
Connection : SUCCESS
Projects   : 1 found

  Name  : Master Control Program
  ID    : 5e20d373-0ff5-4c5b-8d91-6ae97e61aa14
```

This confirms:
- The PAT is valid and active
- The PAT has access to the `mvishnukiran05` organisation
- The project `Master Control Program` exists and is accessible
- All future automation scripts can use this PAT

---

## 3. Our Azure DevOps Setup

| Item | Value |
|------|-------|
| Organisation | `mvishnukiran05` |
| Organisation URL | `https://dev.azure.com/mvishnukiran05` |
| Project Name | `Master Control Program` |
| Project ID | `5e20d373-0ff5-4c5b-8d91-6ae97e61aa14` |
| PAT Name | `mcp-pat` |
| PAT Scope | Full access |
| PAT Org Scope | `mvishnukiran05` (specific org — not global) |

---

## 4. What the PAT Enables (Automation Scope)

The PAT allows our PowerShell scripts to perform all of the following
without any manual browser interaction:

| Action | API Used |
|--------|---------|
| Create Repository (MCPDevOps) | `POST /git/repositories` |
| Push Terraform files | Git push over HTTPS with PAT |
| Create Variable Group | `POST /distributedtask/variablegroups` |
| Add Secret Variables (ARM creds) | Same variable group API |
| Create Build Pipeline | `POST /pipelines` |
| Trigger Pipeline Run | `POST /pipelines/{id}/runs` |
| Check Pipeline Status | `GET /pipelines/{id}/runs/{runId}` |

---

## 5. Security Rules for the PAT

| Rule | Reason |
|------|--------|
| Never store PAT in any file or git repo | Git history is permanent — leaked PAT = full org access |
| Never log PAT in pipeline output | Pipelines are visible to team members |
| PAT is used only in memory during script execution | Disappears when PowerShell session ends |
| PAT expires (set to 30 days) | Reduces risk window if leaked |
| Revoke immediately if exposed | Go to Azure DevOps → Personal Access Tokens → Revoke |

---

## 6. Microsoft Policy Note

> "Beginning December 1, 2026, Global Personal Access Tokens (PATs)
> scoped to all accessible organizations will no longer be supported."

Our PAT `mcp-pat` is scoped to `mvishnukiran05` (specific org).
This is the correct approach and will continue to work after December 2026.

---

## 7. How to Renew the PAT When It Expires

1. Go to: `https://dev.azure.com/mvishnukiran05/_usersSettings/tokens`
2. Find `mcp-pat` in the list
3. Click the token name → click **Regenerate**
4. Copy the new token value
5. Update any scripts that reference the old token

---

## 8. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-001_azure_devops_pat_and_secrets_setup.md | PAT + ARM Secret setup guide |
| PAT-CREATION-GUIDE.md | Step-by-step PAT creation walkthrough |
| TDD-003 (upcoming) | ARM Client Secret & Variable Group setup |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_110000_tdd_002_azure_devops_pat_connection | 2026-06-03 | Dev DevOps Agent | Initial creation — PAT verified |
