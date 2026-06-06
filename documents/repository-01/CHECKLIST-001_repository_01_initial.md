# Repository-01 Checklist — CHECKLIST-001
# Project  : MCPDevOps
# Version  : 20260603_140000_checklist_001_repository_01_initial
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Snapshot : Initial — nothing implemented yet

---

## How This Checklist Works

- Each checklist file is a SNAPSHOT in time — never edited after creation
- When a step is completed, a NEW checklist file is created (CHECKLIST-002, CHECKLIST-003, ...)
- Each new file shows the updated status
- This way you always have a clear history of what changed and when

---

## Step Status Legend

| Symbol | Meaning |
|--------|---------|
| `[ ]` | Pending — not started |
| `[>]` | In Progress — currently being worked on |
| `[x]` | Done — completed and verified |
| `[!]` | Blocked — waiting for something |

---

## Repository-01 Checklist

### PHASE 1 — Repository Setup

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 1 | Create Repository `MCPDevOps` in Azure DevOps | `[ ]` | Via PowerShell REST API |
| 2 | Create folder structure inside repo (`terraform/` + `pipelines/`) | `[ ]` | Done via git push |
| 3 | Push Terraform files into `terraform/` folder | `[ ]` | main.tf, variables.tf, outputs.tf, terraform.tfvars |
| 4 | Push pipeline file into `pipelines/` folder | `[ ]` | azure-pipelines.yml |

---

### PHASE 2 — Azure DevOps Configuration

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 5 | Create Azure Storage Account `samcpterraformstate` | `[ ]` | Remote state for Terraform — RG: rg-terraform-state |
| 6 | Create Variable Group `terraform-secret-vars` | `[ ]` | 4 ARM secrets — via PowerShell REST API |
| 7 | Create Service Connection `azure-sc-terraform` | `[ ]` | Links Azure DevOps to Azure subscription |

---

### PHASE 3 — Pipeline Creation

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 8 | Create Build Pipeline (CI) | `[ ]` | Reads azure-pipelines.yml — runs init, validate, plan, publish artifact |
| 9 | Create Release Pipeline (CD) | `[ ]` | Manual Approval Gate → terraform apply |

---

### PHASE 4 — Execution & Verification

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 10 | Trigger Build Pipeline — confirm it runs green | `[ ]` | Check all 4 stages pass |
| 11 | Approve Release Pipeline gate | `[ ]` | Manual click in Azure DevOps UI |
| 12 | Confirm terraform apply runs successfully | `[ ]` | Release Pipeline logs show apply complete |
| 13 | Verify `rg-mcp-dev` exists in Azure Portal | `[ ]` | Location: Central India, State: Succeeded |

---

## What Each Phase Means

### PHASE 1 — Repository Setup
The code repository is the foundation. Without it, there is nothing to build
or deploy. We push the Terraform scripts here so the pipeline can read them.

### PHASE 2 — Azure DevOps Configuration
Before pipelines can run, three things must exist:
- **Storage Account** — where Terraform saves its state file (knows what it already created)
- **Variable Group** — where ARM secrets live securely (pipeline reads them at runtime)
- **Service Connection** — the trust bridge between Azure DevOps and Azure subscription

### PHASE 3 — Pipeline Creation
Two pipelines. Two different jobs.

#### Build Pipeline (CI) — What It Does
```
Code pushed → pipeline triggers automatically
    ↓
terraform init     → downloads azurerm provider, connects to remote state
    ↓
terraform validate → checks syntax, catches errors before any Azure call
    ↓
terraform plan     → calls Azure API, calculates exactly what will change
                     shows: "+ azurerm_resource_group will be created"
    ↓
Publish artifact   → saves the plan file (tfplan) for Release Pipeline to use
```
**Important:** At the end of Build Pipeline — NOTHING is created in Azure.
It only validates and plans. Safe to run as many times as needed.

#### Release Pipeline (CD) — What It Does
```
Build artifact (tfplan) arrives
    ↓
Manual Approval Gate
    → Someone in the team must click APPROVE
    → This is an enterprise safety control
    → Prevents accidental or unauthorised deployments
    ↓ (only if approved)
terraform apply tfplan
    → Sends create request to Azure Resource Manager
    → Azure creates rg-mcp-dev in Central India
    → Terraform writes result to remote state file
    ↓
Deployment complete
```
**Important:** This is the only step that actually creates resources in Azure.
The Manual Approval Gate is what makes this enterprise-grade.

---

### PHASE 4 — Execution & Verification
Running the pipeline end-to-end and confirming the resource group
is visible and healthy in the Azure Portal.

---

## Why Build + Release (Not One Pipeline)?

| Reason | Explanation |
|--------|------------|
| Separation of concerns | Planning and applying are two different risk levels |
| Manual approval gate | Enterprise standard — no automated apply without human sign-off |
| Auditability | Every apply is tied to an approved artifact — full audit trail |
| Rollback safety | If plan looks wrong, you reject at approval gate — nothing gets created |
| Reusability | Same plan artifact can be approved and applied to multiple environments |

---

## Credentials Ready

| Item | Status |
|------|--------|
| PAT (mcp-pat) | Ready |
| ARM_CLIENT_ID | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| ARM_CLIENT_SECRET | Ready (memory only) |
| ARM_TENANT_ID | `d4bedd23-f252-4975-8312-b195d1954be3` |
| ARM_SUBSCRIPTION_ID | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |

All credentials are available. No blockers.

---

## Revision History

| Checklist | Date | Change |
|-----------|------|--------|
| CHECKLIST-001 | 2026-06-03 | Initial snapshot — all steps pending |
