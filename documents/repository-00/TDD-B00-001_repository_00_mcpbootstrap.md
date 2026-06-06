# Technical Design Document — TDD-B00-001
# Repository 0 — MCPBootstrap — Design and Execution
# Project  : MCPDevOps
# Version  : 20260603_183000_tdd_b00_001_repository_00_mcpbootstrap
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document explains:
- Why Repository 0 (MCPBootstrap) was created
- What it contains and what each file does
- How it differs from Repository 1 (MCPDevOps)
- How its pipeline works (local state + artifact)
- How to use it to create or destroy the Terraform state storage

---

## 1. Why Repository 0 Exists

The user correctly identified that `rg-terraform-state` and `samcpterraformstate`
must be created by someone before the main pipeline can run.

Rather than creating them with a one-off PowerShell script (lost forever after execution),
Repository 0 stores the Terraform code that manages this bootstrap infrastructure.

**Benefits:**
- Everything is code — tracked in Git
- To delete: run `terraform destroy` via the same pipeline
- To recreate: run the pipeline again
- Audit trail — Git history shows every change

---

## 2. The Bootstrap Problem — Why Two Repos

```
Repository 1 (MCPDevOps) needs:
  → samcpterraformstate to store its state

samcpterraformstate is created by:
  → Repository 0 (MCPBootstrap)

Repository 0 cannot use samcpterraformstate as its own backend
  → Because it doesn't exist yet when Repo 0 runs for the first time

Solution:
  → Repository 0 uses LOCAL state (stored as pipeline artifact)
  → Repository 1 uses REMOTE state (stored in samcpterraformstate)
```

---

## 3. Repository Structure

```
MCPBootstrap/
├── terraform/
│   ├── main.tf               ← Defines 3 Azure resources (RG + SA + Container)
│   ├── variables.tf          ← ARM credentials + resource name variables
│   ├── outputs.tf            ← Outputs: names and IDs of created resources
│   └── terraform.tfvars      ← Non-sensitive default values
└── pipelines/
    └── azure-pipelines-bootstrap.yml  ← Bootstrap CI pipeline
```

---

## 4. What Each Terraform File Does

### main.tf

Creates 3 Azure resources in order:

```hcl
# Resource 1 — Resource Group
resource "azurerm_resource_group" "terraform_state_rg" {
  name     = "rg-terraform-state"
  location = "Central India"
}

# Resource 2 — Storage Account (depends on Resource 1)
resource "azurerm_storage_account" "terraform_state_sa" {
  name                     = "samcpterraformstate"
  resource_group_name      = azurerm_resource_group.terraform_state_rg.name
  account_tier             = "Standard"
  account_replication_type = "LRS"    ← 3 copies, same datacenter
  min_tls_version          = "TLS1_2" ← Security requirement
}

# Resource 3 — Blob Container (depends on Resource 2)
resource "azurerm_storage_container" "terraform_state_container" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.terraform_state_sa.name
  container_access_type = "private"   ← No public access
}
```

**Key difference from MCPDevOps main.tf:** No `backend "azurerm"` block.
This means Terraform uses local state (default behaviour).

### variables.tf

Defines 8 variables:
- 4 sensitive ARM credentials (client_id, client_secret, tenant_id, subscription_id)
- 4 non-sensitive defaults (resource group name, location, storage account name, container name)

### outputs.tf

After `terraform apply`, prints:
- `state_resource_group_name` — `rg-terraform-state`
- `storage_account_name` — `samcpterraformstate`
- `container_name` — `tfstate`
- `storage_account_id` — Full Azure resource ID

### terraform.tfvars

Non-sensitive defaults only:
```hcl
state_resource_group_name = "rg-terraform-state"
location                  = "Central India"
storage_account_name      = "samcpterraformstate"
container_name            = "tfstate"
```

---

## 5. How the Pipeline Works — Local State + Artifact Pattern

### The Problem with Local State in Pipelines

```
Run 1: Agent runs terraform apply → state written to /home/agent/.../terraform.tfstate
       Pipeline finishes → Agent VM DESTROYED → state file GONE

Run 2: New agent → no state file → Terraform thinks nothing exists
       terraform apply → tries to create rg-terraform-state again → Azure error
```

### The Solution — Pipeline Artifact

```
Run 1:
  ┌─ Download artifact (none exists — first run, skip with continueOnError) ─┐
  │                                                                           │
  ├─ terraform init (local state)                                             │
  │                                                                           │
  ├─ terraform apply → creates 3 resources → terraform.tfstate written        │
  │                                                                           │
  └─ Publish terraform.tfstate as artifact "bootstrap-tfstate" ──────────────┘

Run 2:
  ┌─ Download artifact "bootstrap-tfstate" → terraform.tfstate restored ─────┐
  │                                                                           │
  ├─ terraform init (finds existing local state)                              │
  │                                                                           │
  ├─ terraform apply → reads state → resources already exist → no changes     │
  │                                                                           │
  └─ Publish updated terraform.tfstate as artifact ───────────────────────────┘
```

The state file is preserved between pipeline runs via Azure DevOps pipeline artifacts.

---

## 6. Pipeline File — Section by Section

```yaml
trigger:
  branches:
    include: [main]
  paths:
    include: [terraform/**]     ← Only trigger on Terraform changes
```

```yaml
variables:
  - group: terraform-secret-vars     ← Reads ARM credentials
  - name: TF_WORKING_DIR
    value: '.../terraform'
  - name: TF_VERSION
    value: '1.7.5'
```

```yaml
steps:
  1. Install Terraform 1.7.5
  2. Download previous tfstate artifact (continueOnError: true — first run has none)
  3. terraform init (local state — no backendServiceArm needed)
  4. terraform validate
  5. terraform apply -auto-approve (creates all 3 bootstrap resources)
  6. Publish terraform.tfstate as artifact "bootstrap-tfstate"
```

---

## 7. Comparison — Repository 0 vs Repository 1

| Feature | Repo 0 (MCPBootstrap) | Repo 1 (MCPDevOps) |
|---------|----------------------|-------------------|
| Purpose | Creates state storage | Creates project infra |
| State location | Local (pipeline artifact) | Remote (samcpterraformstate) |
| Backend block | None | `backend "azurerm"` |
| Pipeline type | Apply only (auto-approve) | Plan → artifact → Release → Apply |
| Approval gate | None | Manual approval before apply |
| Trigger | terraform/** on main | terraform/** on main |
| Run frequency | Once (rarely after) | Every infra change |

---

## 8. How to Delete the Bootstrap Infrastructure

If `rg-terraform-state` needs to be deleted (complete teardown):

1. Go to MCPBootstrap pipeline in Azure DevOps
2. Add a new stage: `terraform destroy -auto-approve`
3. Run the pipeline
4. All 3 resources are deleted cleanly

Or run locally:
```powershell
terraform destroy -auto-approve `
  -var="client_id=..." `
  -var="client_secret=..." `
  -var="tenant_id=..." `
  -var="subscription_id=..."
```

---

## 9. Execution Results

| Step | Action | Push ID | Commit ID | Result |
|------|--------|---------|-----------|--------|
| B0-1 | Created MCPBootstrap repo | — | — | Repo ID: `669e7823` |
| B0-2 | Pushed folder structure | 19 | `5b75dd4d` | terraform/ + pipelines/ |
| B0-3 | Pushed Terraform files | 20 | `2fc9fbbf` | 4 .tf files |
| B0-4 | Pushed pipeline file | 21 | `acd66cce` | azure-pipelines-bootstrap.yml |

---

## 10. What Comes Next

Before the MCPBootstrap pipeline can run, two things are needed:

| Step | Item | Required By |
|------|------|------------|
| Step 6 | Variable Group `terraform-secret-vars` | Pipeline reads ARM secrets from it |
| Step 7 | Service Connection `azure-sc-terraform` | Pipeline authenticates to Azure with it |

These are shared between Repository 0 and Repository 1 — created once, used by both.

After Steps 6 and 7: create the MCPBootstrap pipeline (B0-7) → run it (B0-8) → `rg-terraform-state` and `samcpterraformstate` are created → resume MCPDevOps from Step 8.

---

## 11. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-009_why_and_what_storage_account.md | Why storage account must exist before main pipeline |
| TDD-010_discussion_two_resource_groups.md | Discussion log — two RGs, bootstrap problem |
| CHECKLIST-B00-001_repository_00_complete.md | Repository 0 step status |
| CHECKLIST-005_step04_pipeline_file_pushed.md | Repository 1 — Phase 1 complete |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_183000_tdd_b00_001_repository_00_mcpbootstrap | 2026-06-03 | Dev DevOps Agent | Initial creation |
