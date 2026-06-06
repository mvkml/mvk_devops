# Technical Design Document — TDD-006
# How to Create Folder Structure in Azure DevOps Repository
# Project  : MCPDevOps
# Version  : 20260603_160000_tdd_006_how_to_create_folder_structure
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document explains:
- Why we need a specific folder structure in the repository
- What folders were created and why
- How the folder structure was pushed using the Azure DevOps REST API
- Why we did NOT use `git clone` to do this
- How to verify the folders exist in the repository

---

## 1. Why Folder Structure Matters

A repository without organisation is just a pile of files.
In an enterprise DevOps project, every file has a specific place.

The folder structure separates:
- **Infrastructure code** (Terraform files) from
- **Pipeline definitions** (YAML files)

This separation makes it clear what each file does and allows the
Build Pipeline to find the correct files when it runs.

---

## 2. Folder Structure Created

```
MCPDevOps/                          ← Root of repository
│
├── terraform/                      ← All Terraform infrastructure files
│   └── .gitkeep                    ← Placeholder (Git cannot track empty folders)
│
└── pipelines/                      ← All pipeline definition files
    └── .gitkeep                    ← Placeholder (Git cannot track empty folders)
```

### What is `.gitkeep`?

Git does not track empty folders — it only tracks files.
To create a folder in Git, at least one file must be inside it.

`.gitkeep` is a standard convention — an empty placeholder file
whose only purpose is to make Git recognise the folder.
It will be replaced by real files in the next steps.

---

## 3. What Will Go Into Each Folder

### `terraform/` — Infrastructure Code
| File | Purpose |
|------|---------|
| `main.tf` | Defines the Resource Group `rg-mcp-dev` to be created in Azure |
| `variables.tf` | Defines ARM credential variables (client_id, secret, tenant, subscription) |
| `outputs.tf` | Outputs after apply: RG name, location, ID |
| `terraform.tfvars` | Default non-sensitive values (RG name, location, environment) |

### `pipelines/` — Pipeline Definition
| File | Purpose |
|------|---------|
| `azure-pipelines.yml` | Defines the Build Pipeline: install Terraform → init → validate → plan → publish artifact |

---

## 4. Why We Used REST API Instead of `git clone`

### The Problem with `git clone`

When you run:
```
git clone https://PAT@dev.azure.com/org/project/_git/repo
```

Git stores the full URL — including the PAT token — inside `.git/config`:
```
[remote "origin"]
    url = https://2FLkBzYj...@dev.azure.com/...
```

This file is stored permanently on disk. The PAT token is now:
- Written to a file
- Visible to anyone with access to that machine
- Potentially committed to another repo by accident

This violates our security rule:
> **PAT must NEVER be stored in any file or git repo.**

### The Safe Alternative — REST API Push

Instead of cloning locally and pushing, we called the Azure DevOps
**Pushes REST API** directly from PowerShell.

```
POST https://dev.azure.com/{org}/_apis/git/repositories/{repoId}/pushes
```

This sends the file content directly to Azure DevOps over HTTPS.
The PAT is only in the HTTP Authorization header — in memory only.
Nothing is written to disk.

---

## 5. How It Works — REST API Push (Internals)

```
PowerShell (in memory)
      │
      │  POST /git/repositories/{repoId}/pushes
      │  Header: Authorization: Basic <base64-PAT>
      │  Body:
      │  {
      │    refUpdates: [ { name: "refs/heads/main", oldObjectId: "<current-commit>" } ],
      │    commits: [
      │      {
      │        comment: "Step 2: Create folder structure",
      │        changes: [
      │          { changeType: "add", path: "/terraform/.gitkeep",  content: "" },
      │          { changeType: "add", path: "/pipelines/.gitkeep",  content: "" }
      │        ]
      │      }
      │    ]
      │  }
      ▼
Azure DevOps Git Service
      │
      │  Validates PAT
      │  Checks oldObjectId matches current branch tip
      │  Creates new commit with the two files
      │  Advances refs/heads/main to new commit
      ▼
Response:
      {
        pushId:   16,
        commits:  [ { commitId: "61f14206...", comment: "Step 2: ..." } ],
        pushedBy: { displayName: "vishnu kiran" }
      }
```

### Key Concept — `oldObjectId`

Before pushing, we must tell Azure DevOps what the current latest commit is.
This is the `oldObjectId`. It is a safety check:

- If two people try to push at the same time, only one can match the `oldObjectId`
- The second push will be rejected (like a git conflict)
- This prevents overwriting each other's work

We got the `oldObjectId` by calling:
```
GET /git/repositories/{repoId}/refs?filter=heads/main
```
Which returned: `d3d586778f1ff6aa2be3c9c154b8143911dcccd9`

---

## 6. Full PowerShell Script Used

```powershell
# ─────────────────────────────────────────────────────────
# STEP 2 — Create Folder Structure in MCPDevOps Repository
# Uses Azure DevOps REST API — PAT never written to disk
# ─────────────────────────────────────────────────────────

$PAT    = "your-pat-token-here"
$org    = "mvishnukiran05"
$repoId = "a09661d3-99e4-4aff-b832-a79e352f6c36"

# Step A: Encode PAT
$encodedPAT = [Convert]::ToBase64String(
                  [Text.Encoding]::ASCII.GetBytes(":$PAT")
              )
$headers = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# Step B: Get current commit ID of main branch
$refUrl    = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/refs?filter=heads/main&api-version=7.0"
$refResp   = Invoke-RestMethod -Uri $refUrl -Headers $headers -Method Get
$oldCommit = $refResp.value[0].objectId

# Step C: Build push body
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step 2: Create terraform/ and pipelines/ folder structure"
            changes = @(
                @{
                    changeType = "add"
                    item       = @{ path = "/terraform/.gitkeep" }
                    newContent = @{ content = ""; contentType = "rawtext" }
                },
                @{
                    changeType = "add"
                    item       = @{ path = "/pipelines/.gitkeep" }
                    newContent = @{ content = ""; contentType = "rawtext" }
                }
            )
        }
    )
} | ConvertTo-Json -Depth 10

# Step D: Push to repository
$pushUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/pushes?api-version=7.0"
$response = Invoke-RestMethod -Uri $pushUrl -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS"
Write-Host "Push ID   : $($response.pushId)"
Write-Host "Commit ID : $($response.commits[0].commitId)"
Write-Host "Author    : $($response.pushedBy.displayName)"
```

---

## 7. Result — What Was Created

| Item | Value |
|------|-------|
| Push ID | `16` |
| Commit ID | `61f14206cb412c49ca20d664bc7e7da060da82e2` |
| Commit Message | `Step 2: Create terraform/ and pipelines/ folder structure` |
| Author | `vishnu kiran` |
| Files Created | `/terraform/.gitkeep` |
| | `/pipelines/.gitkeep` |
| Branch | `refs/heads/main` |
| Date | 2026-06-03 |

---

## 8. How to Verify in Azure DevOps UI

1. Go to: `https://dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps`
2. Click **Files** tab on the left
3. You should see two folders: `terraform/` and `pipelines/`
4. Click into either folder — you will see `.gitkeep` inside

---

## 9. What Comes Next (Step 3)

Now that the folders exist, the next step is to push the actual Terraform files
into `terraform/`:

| File | Destination |
|------|-------------|
| `main.tf` | `/terraform/main.tf` |
| `variables.tf` | `/terraform/variables.tf` |
| `outputs.tf` | `/terraform/outputs.tf` |
| `terraform.tfvars` | `/terraform/terraform.tfvars` |

These files already exist in our local `files/` folder.
They will be pushed using the same REST API push method.

---

## 10. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-004_repository_and_pipeline_steps.md | Full 13-step plan |
| TDD-005_how_to_create_repository.md | How the repository was created |
| CHECKLIST-003_step02_folder_structure_created.md | Checklist — Step 2 marked Done |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_160000_tdd_006_how_to_create_folder_structure | 2026-06-03 | Dev DevOps Agent | Initial creation — folder structure pushed via REST API |
