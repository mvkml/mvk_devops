# Repository-01 Checklist — CHECKLIST-003
# Project  : MCPDevOps
# Version  : 20260603_150100_checklist_003_step02_folder_structure_created
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Snapshot : Step 2 complete — folder structure pushed to MCPDevOps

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
| 1 | Create Repository `MCPDevOps` in Azure DevOps | `[x]` | Verified via REST API — repo already existed |
| 2 | Create folder structure inside repo (`terraform/` + `pipelines/`) | `[x]` | Pushed via REST API — Push ID 16, Commit 61f14206 |
| 3 | Push Terraform files into `terraform/` folder | `[>]` | Next step |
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

## Step 2 — Verification Details

| Item | Value |
|------|-------|
| Method | Azure DevOps REST API — POST /git/repositories/{id}/pushes |
| Push ID | `16` |
| Commit ID | `61f14206cb412c49ca20d664bc7e7da060da82e2` |
| Commit Message | `Step 2: Create terraform/ and pipelines/ folder structure` |
| Author | `vishnu kiran` |
| Files Created | `/terraform/.gitkeep`, `/pipelines/.gitkeep` |
| Verified On | 2026-06-03 |

---

## Revision History

| Checklist | Date | Change |
|-----------|------|--------|
| CHECKLIST-001 | 2026-06-03 | Initial — all steps pending |
| CHECKLIST-002 | 2026-06-03 | Step 1 Done — repo verified |
| CHECKLIST-003 | 2026-06-03 | Step 2 Done — folder structure pushed |
