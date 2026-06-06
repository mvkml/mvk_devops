# Repository-01 Checklist — CHECKLIST-002
# Project  : MCPDevOps
# Version  : 20260603_140100_checklist_002_step01_repo_created
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Snapshot : Step 1 complete — Repository MCPDevOps confirmed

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
| 1 | Create Repository `MCPDevOps` in Azure DevOps | `[x]` | Already existed — verified via REST API |
| 2 | Create folder structure inside repo (`terraform/` + `pipelines/`) | `[>]` | Next step |
| 3 | Push Terraform files into `terraform/` folder | `[ ]` | main.tf, variables.tf, outputs.tf, terraform.tfvars |
| 4 | Push pipeline file into `pipelines/` folder | `[ ]` | azure-pipelines.yml |

---

### PHASE 2 — Azure DevOps Configuration

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 5 | Create Azure Storage Account `samcpterraformstate` | `[ ]` | Remote state — RG: rg-terraform-state |
| 6 | Create Variable Group `terraform-secret-vars` | `[ ]` | 4 ARM secrets — via PowerShell REST API |
| 7 | Create Service Connection `azure-sc-terraform` | `[ ]` | Links Azure DevOps to Azure subscription |

---

### PHASE 3 — Pipeline Creation

| Step | Task | Status | Notes |
|------|------|--------|-------|
| 8 | Create Build Pipeline (CI) | `[ ]` | Reads azure-pipelines.yml |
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

## Step 1 — Verification Details

| Item | Value |
|------|-------|
| Repository Name | `MCPDevOps` |
| Repository ID | `a09661d3-99e4-4aff-b832-a79e352f6c36` |
| Clone URL | `https://mvishnukiran05@dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps` |
| Default Branch | `refs/heads/main` |
| Verified On | 2026-06-03 |
| Method | REST API — GET /git/repositories |

---

## Revision History

| Checklist | Date | Change |
|-----------|------|--------|
| CHECKLIST-001 | 2026-06-03 | Initial snapshot — all steps pending |
| CHECKLIST-002 | 2026-06-03 | Step 1 marked Done — repo verified via REST API |
