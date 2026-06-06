# Technical Design Document — TDD-007
# How to Push Terraform Files into the Repository
# Project  : MCPDevOps
# Version  : 20260603_170000_tdd_007_how_to_push_terraform_files
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document explains:
- What Terraform files are and what each one does
- Why these files are needed in the repository
- How the files were pushed using the Azure DevOps REST API
- What content is inside each file and why
- How Terraform uses these files to create the Resource Group

---

## 1. What Are Terraform Files?

Terraform is an Infrastructure as Code (IaC) tool.
Instead of clicking through the Azure Portal to create resources,
you write code that describes what you want — and Terraform creates it.

Think of it like this:
```
Without Terraform: You click → Azure creates → You click again next time
With Terraform:    You write code → Terraform reads code → Azure creates
                   Next time: same code → same result → consistent
```

This is enterprise-grade because:
- Every resource is documented in code
- Every change is tracked in Git
- The same environment can be recreated identically at any time

---

## 2. The 4 Terraform Files and What Each Does

### File 1 — `main.tf` (The Most Important File)

This is the core file. It defines:
- Which cloud provider to use (Azure)
- Where to store the Terraform state (remote state)
- What resource to create (the Resource Group)

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"           ← Use Azure provider version 3.x
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"     ← Where state is stored
    storage_account_name = "samcpterraformstate"    ← Storage account name
    container_name       = "tfstate"                ← Blob container
    key                  = "terraform.tfstate"      ← State file name
  }
}

provider "azurerm" {
  features {}
  client_id       = var.client_id       ← From Variable Group (secret)
  client_secret   = var.client_secret   ← From Variable Group (secret)
  tenant_id       = var.tenant_id       ← From Variable Group (secret)
  subscription_id = var.subscription_id ← From Variable Group (secret)
}

resource "azurerm_resource_group" "mcp_rg" {
  name     = var.resource_group_name    ← "rg-mcp-dev"
  location = var.location               ← "Central India"

  tags = {
    Environment = var.environment       ← "Dev"
    Project     = "MasterControlProgram"
    ManagedBy   = "Terraform"
    CreatedBy   = "AzureDevOps"
  }
}
```

**What this creates:** Resource Group `rg-mcp-dev` in Central India with 4 tags.

---

### File 2 — `variables.tf` (Variable Definitions)

This file declares all variables that `main.tf` uses.
It does NOT contain the actual values — it only defines the shape.

```hcl
variable "client_id" {
  description = "Azure Service Principal Client ID"
  type        = string
  sensitive   = true    ← Terraform will mask this in logs
}

variable "client_secret" {
  description = "Azure Service Principal Client Secret"
  type        = string
  sensitive   = true    ← Terraform will mask this in logs
}

variable "tenant_id" { ... sensitive = true }
variable "subscription_id" { ... sensitive = true }

variable "resource_group_name" {
  default = "rg-mcp-dev"       ← Default value used unless overridden
}

variable "location" {
  default = "Central India"
}

variable "environment" {
  default = "Dev"
}
```

**Rule:** Variables marked `sensitive = true` are never printed in
Terraform plan or apply output — they show as `(sensitive value)`.

---

### File 3 — `outputs.tf` (What Terraform Reports After Apply)

After `terraform apply` runs successfully, Terraform prints output values.
These are useful for other scripts or pipelines that need to know what was created.

```hcl
output "resource_group_name" {
  value = azurerm_resource_group.mcp_rg.name
  # Prints: rg-mcp-dev
}

output "resource_group_location" {
  value = azurerm_resource_group.mcp_rg.location
  # Prints: centralindia
}

output "resource_group_id" {
  value = azurerm_resource_group.mcp_rg.id
  # Prints: /subscriptions/ce658dab-.../resourceGroups/rg-mcp-dev
}
```

---

### File 4 — `terraform.tfvars` (Non-Sensitive Default Values)

This file provides values for the non-sensitive variables.
Sensitive values (ARM credentials) are NOT here — they come from the Variable Group.

```hcl
# Non-sensitive only — ARM secrets injected by pipeline
resource_group_name = "rg-mcp-dev"
location            = "Central India"
environment         = "Dev"
```

**Why not put ARM secrets here?**
- This file is committed to Git — Git history is permanent
- Anyone with repo access can see this file forever
- Secrets in Git = security breach
- ARM secrets live only in the Azure DevOps Variable Group (encrypted)

---

## 3. How the Files Work Together

```
variables.tf          terraform.tfvars         Variable Group (Azure DevOps)
─────────────         ────────────────         ──────────────────────────────
Declares variables → Provides safe values   → Provides secret values at runtime
                      (rg name, location)      (client_id, client_secret, etc.)
        │                    │                          │
        └────────────────────┴──────────────────────────┘
                                    │
                                    ▼
                               main.tf
                      Reads all variable values
                      Connects to Azure as Service Principal
                      Creates azurerm_resource_group
                                    │
                                    ▼
                               outputs.tf
                      Prints name, location, ID of created RG
```

---

## 4. What is Terraform Remote State?

When Terraform creates resources, it tracks what it created in a **state file**.

```
Without state file:  Terraform does not know what already exists
                     → runs again → tries to create duplicate → error

With state file:     Terraform knows rg-mcp-dev already exists
                     → runs again → sees no change → does nothing (safe)
```

### Our Remote State Configuration

| Setting | Value | Meaning |
|---------|-------|---------|
| Resource Group | `rg-terraform-state` | RG that holds the storage account |
| Storage Account | `samcpterraformstate` | Azure Blob Storage account |
| Container | `tfstate` | Blob container inside the storage account |
| Key | `terraform.tfstate` | The actual state file name |

This state file lives in Azure — not on any developer's machine.
This means any pipeline agent can pick up the state and continue from where it left off.

---

## 5. How Files Were Pushed — REST API Method

The same secure method used in Step 2 was used here.
All 4 files were pushed in a single commit.

### Why Single Commit?
All 4 files belong together — they are incomplete without each other.
Pushing them together means the repository is always in a valid state.

### Content Encoding
File content was Base64 encoded before sending:

```powershell
$content = [Convert]::ToBase64String(
               [Text.Encoding]::UTF8.GetBytes(
                   (Get-Content "path/to/file.tf" -Raw)
               )
           )
```

This ensures:
- Special characters (curly braces, quotes, equals signs) are preserved exactly
- No JSON encoding conflicts
- Binary-safe transfer

---

## 6. Full PowerShell Script Used

```powershell
# ─────────────────────────────────────────────────────────────
# STEP 3 — Push Terraform Files into terraform/ folder
# Uses Azure DevOps REST API — PAT never written to disk
# ─────────────────────────────────────────────────────────────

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

# Step B: Get current commit ID
$refUrl    = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/refs?filter=heads/main&api-version=7.0"
$refResp   = Invoke-RestMethod -Uri $refUrl -Headers $headers -Method Get
$oldCommit = $refResp.value[0].objectId

# Step C: Read and Base64 encode file contents
$mainTf      = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "files\main.tf"          -Raw)))
$variablesTf = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "files\variables.tf"    -Raw)))
$outputsTf   = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "files\outputs.tf"      -Raw)))
$tfvars      = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "files\terraform.tfvars" -Raw)))

# Step D: Build push body with all 4 files
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step 3: Push Terraform files into terraform/ folder"
            changes = @(
                @{ changeType = "add"; item = @{ path = "/terraform/main.tf"          }; newContent = @{ content = $mainTf;      contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/variables.tf"     }; newContent = @{ content = $variablesTf; contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/outputs.tf"       }; newContent = @{ content = $outputsTf;   contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/terraform.tfvars" }; newContent = @{ content = $tfvars;      contentType = "base64encoded" } }
            )
        }
    )
} | ConvertTo-Json -Depth 10

# Step E: Push
$pushUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/pushes?api-version=7.0"
$response = Invoke-RestMethod -Uri $pushUrl -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS"
Write-Host "Push ID   : $($response.pushId)"
Write-Host "Commit ID : $($response.commits[0].commitId)"
Write-Host "Author    : $($response.pushedBy.displayName)"
```

---

## 7. Result — What Was Pushed

| Item | Value |
|------|-------|
| Push ID | `17` |
| Commit ID | `8ec96a150d93aae6e0999394f830e002bf4a4534` |
| Commit Message | `Step 3: Push Terraform files into terraform/ folder` |
| Author | `vishnu kiran` |
| Files Pushed | `/terraform/main.tf` |
| | `/terraform/variables.tf` |
| | `/terraform/outputs.tf` |
| | `/terraform/terraform.tfvars` |
| Branch | `refs/heads/main` |
| Date | 2026-06-03 |

---

## 8. How to Verify in Azure DevOps UI

1. Go to: `https://dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps`
2. Click **Files** tab
3. Click `terraform/` folder
4. You should see all 4 files: `main.tf`, `variables.tf`, `outputs.tf`, `terraform.tfvars`
5. Click any file to read its content

---

## 9. What Comes Next (Step 4)

The `terraform/` folder is complete.
Next is the `pipelines/` folder — push `azure-pipelines.yml`.

This file tells the Build Pipeline exactly what to do:
- Install Terraform
- Run `terraform init`
- Run `terraform validate`
- Run `terraform plan`
- Publish the plan as an artifact

---

## 10. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-004_repository_and_pipeline_steps.md | Full 13-step plan |
| TDD-006_how_to_create_folder_structure.md | How folders were created (Step 2) |
| CHECKLIST-004_step03_terraform_files_pushed.md | Checklist — Step 3 marked Done |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_170000_tdd_007_how_to_push_terraform_files | 2026-06-03 | Dev DevOps Agent | Initial creation — all 4 Terraform files pushed and documented |
