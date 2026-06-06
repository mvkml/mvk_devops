# Technical Design Document — TDD-005
# How to Create a Repository in Azure DevOps
# Project  : MCPDevOps
# Version  : 20260603_150000_tdd_005_how_to_create_repository
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document explains:
- What an Azure DevOps repository is and why we need it
- The exact steps to create one using PowerShell
- What happened when we created `MCPDevOps`
- How to verify the repository was created successfully
- What the repository will contain for this project

---

## 1. What is an Azure DevOps Repository?

An Azure DevOps Repository is a **Git repository** hosted inside Azure DevOps.
It is the central location where all code lives — Terraform files, pipeline
definitions, and any other project files.

Without a repository, there is nothing for the pipeline to read and nothing
to trigger a build.

### In Our Project
| Item | Value |
|------|-------|
| Repository Name | `MCPDevOps` |
| Organisation | `mvishnukiran05` |
| Project | `Master Control Program` |
| Type | Git |
| Default Branch | `main` |

---

## 2. Prerequisites Before Creating a Repository

Before running the creation script, the following must be available:

| Prerequisite | Value | Status |
|-------------|-------|--------|
| Azure DevOps PAT | `mcp-pat` — Full access to `mvishnukiran05` | Ready |
| Organisation name | `mvishnukiran05` | Known |
| Project ID | `5e20d373-0ff5-4c5b-8d91-6ae97e61aa14` | Known |
| Repository name | `MCPDevOps` | Decided |

---

## 3. Steps to Create the Repository

### Step 3.1 — Set Variables in PowerShell

```powershell
$PAT       = "your-pat-token-here"     # paste PAT — never save to file
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$repoName  = "MCPDevOps"
```

### Step 3.2 — Encode PAT for Basic Authentication

Azure DevOps REST API uses Basic Auth. The PAT must be Base64 encoded
with a colon prefix before sending.

```powershell
$encodedPAT = [Convert]::ToBase64String(
                  [Text.Encoding]::ASCII.GetBytes(":$PAT")
              )
$headers = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}
```

### Step 3.3 — Build the Request Body

The body tells Azure DevOps the name of the new repository.

```powershell
$body = @{
    name = $repoName    # "MCPDevOps"
} | ConvertTo-Json
```

### Step 3.4 — Call the REST API to Create the Repository

```powershell
$url = "https://dev.azure.com/$org/$projectId/_apis/git/repositories?api-version=7.0"

$response = Invoke-RestMethod `
    -Uri     $url `
    -Headers $headers `
    -Method  Post `
    -Body    $body
```

### Step 3.5 — Read the Response

If successful, the response contains:

```powershell
Write-Host "Repository Name : $($response.name)"
Write-Host "Repository ID   : $($response.id)"
Write-Host "Clone URL       : $($response.remoteUrl)"
Write-Host "Default Branch  : $($response.defaultBranch)"
```

---

## 4. Full PowerShell Script (All Steps Combined)

```powershell
# ─────────────────────────────────────────────────────
# CREATE REPOSITORY — MCPDevOps
# Run in PowerShell — do NOT save this file with PAT
# ─────────────────────────────────────────────────────

$PAT       = "your-pat-token-here"
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$repoName  = "MCPDevOps"

# Step 1: Encode PAT
$encodedPAT = [Convert]::ToBase64String(
                  [Text.Encoding]::ASCII.GetBytes(":$PAT")
              )

# Step 2: Set headers
$headers = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# Step 3: Build body
$body = @{ name = $repoName } | ConvertTo-Json

# Step 4: Create repository
$url = "https://dev.azure.com/$org/$projectId/_apis/git/repositories?api-version=7.0"

try {
    $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body
    Write-Host "SUCCESS"
    Write-Host "Name      : $($response.name)"
    Write-Host "ID        : $($response.id)"
    Write-Host "Clone URL : $($response.remoteUrl)"
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
}
```

---

## 5. Possible Errors and What They Mean

| Error Code | Message | Meaning | Fix |
|-----------|---------|---------|-----|
| 401 | Unauthorized | PAT is wrong or expired | Check PAT value, regenerate if needed |
| 403 | Forbidden | PAT does not have repo permissions | Recreate PAT with full access |
| 404 | Not Found | Organisation or Project ID is wrong | Verify org name and project ID |
| 409 | Conflict | Repository already exists | No action needed — repo is already there |

---

## 6. How to Verify the Repository Was Created

After creation (or to check if it already exists), run this verification script:

```powershell
# ─────────────────────────────────────────────────────
# VERIFY REPOSITORIES — List all repos in project
# ─────────────────────────────────────────────────────

$PAT       = "your-pat-token-here"
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"

$encodedPAT = [Convert]::ToBase64String(
                  [Text.Encoding]::ASCII.GetBytes(":$PAT")
              )
$headers = @{ Authorization = "Basic $encodedPAT" }

$url      = "https://dev.azure.com/$org/$projectId/_apis/git/repositories?api-version=7.0"
$response = Invoke-RestMethod -Uri $url -Headers $headers -Method Get

Write-Host "Total Repositories: $($response.count)"
foreach ($repo in $response.value) {
    Write-Host "---"
    Write-Host "Name      : $($repo.name)"
    Write-Host "ID        : $($repo.id)"
    Write-Host "Clone URL : $($repo.remoteUrl)"
}
```

---

## 7. What We Found When We Ran This

On 2026-06-03 we ran the verification script and found:

```
Total Repositories: 3

--- Repository 1 ---
Name      : Master Control Program
ID        : 884059d6-3ec4-4bd3-8c83-459aa31f252c
Clone URL : https://mvishnukiran05@dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/Master%20Control%20Program

--- Repository 2 ---
Name      : MCPDevOps
ID        : a09661d3-99e4-4aff-b832-a79e352f6c36
Clone URL : https://mvishnukiran05@dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps
Default Branch: refs/heads/main

--- Repository 3 ---
Name      : MCPreqest
ID        : 77f09d70-02c8-4006-9e9e-a4a9a86dc6bd
Clone URL : https://mvishnukiran05@dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPreqest
Default Branch: refs/heads/main
```

### What This Means
- `MCPDevOps` already existed — created previously
- When we tried to create it again, Azure DevOps returned `409 Conflict`
- 409 is not a real error — it means the repository is already there
- **Step 1 is complete**

---

## 8. How REST API Repository Creation Works (Internals)

```
PowerShell Script
      │
      │  POST /git/repositories
      │  Body: { "name": "MCPDevOps" }
      │  Header: Authorization: Basic <base64-encoded-PAT>
      ▼
Azure DevOps REST API
      │
      │  Validates PAT → identifies user
      │  Checks project exists
      │  Checks repo name is not already taken
      │  Creates empty Git repository
      │  Creates default branch (main)
      ▼
Response:
      {
        "name": "MCPDevOps",
        "id": "a09661d3-...",
        "remoteUrl": "https://.../_git/MCPDevOps",
        "defaultBranch": "refs/heads/main"
      }
```

---

## 9. Repository Details for This Project

| Item | Value |
|------|-------|
| Repository Name | `MCPDevOps` |
| Repository ID | `a09661d3-99e4-4aff-b832-a79e352f6c36` |
| Organisation | `mvishnukiran05` |
| Project | `Master Control Program` |
| Project ID | `5e20d373-0ff5-4c5b-8d91-6ae97e61aa14` |
| Clone URL | `https://mvishnukiran05@dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps` |
| Default Branch | `refs/heads/main` |
| Verified On | 2026-06-03 |

---

## 10. What Goes Inside the Repository (Next Steps)

After the repository is created, the following folder structure will be pushed:

```
MCPDevOps/
├── terraform/
│   ├── main.tf           ← Creates rg-mcp-dev in Azure (Central India)
│   ├── variables.tf      ← ARM credential variable definitions
│   ├── outputs.tf        ← Outputs after apply
│   └── terraform.tfvars  ← Non-sensitive default values
│
└── pipelines/
    └── azure-pipelines.yml   ← Build Pipeline definition (CI)
```

This is covered in **Step 2** (folder structure) and **Steps 3–4** (file push).

---

## 11. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-004_repository_and_pipeline_steps.md | Full step list and pipeline design |
| CHECKLIST-002_step01_repo_created.md | Current checklist — Step 1 marked Done |
| TDD-002_azure_devops_pat_connection.md | PAT authentication explained |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_150000_tdd_005_how_to_create_repository | 2026-06-03 | Dev DevOps Agent | Initial creation — repository creation steps + verification documented |
