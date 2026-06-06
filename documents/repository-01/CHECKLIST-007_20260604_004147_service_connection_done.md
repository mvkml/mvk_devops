# CHECKLIST-007 — Step 7: Service Connection Created
**Snapshot:** 20260604_004147_service_connection_done  
**Date:** 2026-06-04

---

## Step 7 Result

| Item | Status |
|------|--------|
| Service Connection `azure-sc-terraform` created | DONE |
| Service Connection ID | `4ed845d8-fd5c-4b3f-b606-2a0a70e6e8f6` |
| Type | AzureRM (Service Principal — Manual) |
| Subscription | `Azure subscription 1` |
| Client Secret stored encrypted | CONFIRMED |
| Script saved | `powershell/repository-01/step_07_create_service_connection.ps1` |

---

## Overall Project Checklist (as of this snapshot)

### Repository 0 — MCPBootstrap

| Step | Description | Status |
|------|-------------|--------|
| B0-1 | Create MCPBootstrap repository | DONE |
| B0-2 | Create folder structure (terraform/, pipelines/) | DONE |
| B0-3 | Push bootstrap Terraform files | DONE |
| B0-4 | Push azure-pipelines-bootstrap.yml | DONE |
| B0-5 | Variable Group `terraform-secret-vars` (shared) | DONE |
| B0-6 | Service Connection `azure-sc-terraform` (shared) | DONE |
| B0-7 | Create Build Pipeline for MCPBootstrap | PENDING |
| B0-8 | Run MCPBootstrap pipeline → creates rg-terraform-state + storage account | PENDING |

### Repository 1 — MCPDevOps

| Step | Description | Status |
|------|-------------|--------|
| 1 | Create MCPDevOps repository | DONE |
| 2 | Create folder structure (terraform/, pipelines/) | DONE |
| 3 | Push Terraform files | DONE |
| 4 | Push azure-pipelines.yml | DONE |
| 5 | Design: bootstrap problem, Repository 0 | DONE |
| 6 | Create Variable Group `terraform-secret-vars` | DONE |
| 7 | Create Service Connection `azure-sc-terraform` | DONE |
| 8 | Create Build Pipeline (CI) for MCPDevOps | PENDING |
| 9 | Create Release Pipeline (CD) with Manual Approval Gate | PENDING |
| 10 | Run MCPBootstrap pipeline end-to-end | PENDING |
| 11 | Run MCPDevOps CI pipeline | PENDING |
| 12 | Approve Manual Gate → terraform apply | PENDING |
| 13 | Verify rg-mcp-dev created in Azure Portal | PENDING |

---

## Shared Infrastructure Complete

Both pipelines (MCPBootstrap and MCPDevOps) now have all shared prerequisites:
- Variable Group `terraform-secret-vars` (ID: 1) — ARM credentials
- Service Connection `azure-sc-terraform` (ID: 4ed845d8-fd5c-4b3f-b606-2a0a70e6e8f6)

---

## Next Step

**Step B0-7** — Create Build Pipeline for MCPBootstrap  
REST API: `POST /build/definitions`  
Repository: MCPBootstrap (`669e7823-fd7a-4766-bba8-1e1068d251b0`)  
YAML file: `pipelines/azure-pipelines-bootstrap.yml`  
Script to create: `powershell/repository-00/step_b00_07_create_build_pipeline.ps1`
