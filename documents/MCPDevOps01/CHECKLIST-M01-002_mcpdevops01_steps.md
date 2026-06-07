# CHECKLIST-M01-002 — MCPDevOps01 Setup Steps
**Project:** MCPDevOps01  
**Date:** 2026-06-07

---

## Phase 1 — Fix VIDHYA Agent

> **Note:** `svc.cmd` is Linux only. `AgentService.exe` cannot self-install from command line.
> The only correct approach on Windows is re-running `config.cmd` as Administrator.

- [x] Open PowerShell **as Administrator**
- [x] `cd C:\azagent\A1`
- [x] `.\config.cmd remove` (deregistered previous config)
- [x] `.\config.cmd` (pool: MCP_VISH, agent: VIDHYA, service: Y)
- [x] Service installed: `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`
- [x] Verify: `Get-Service` → Status Running
- [x] VIDHYA confirmed **online** in Azure DevOps → MCP_VISH pool

---

## Phase 2 — Create state directory on VIDHYA machine

- [x] Open PowerShell (any window)
- [x] `New-Item -ItemType Directory -Force -Path "C:\terraform-state\mcp-devops01"`
- [x] Confirm folder exists at `C:\terraform-state\mcp-devops01\`

---

## Phase 3 — Create MCPDevOps01 Repository in Azure DevOps

- [x] Go to `https://dev.azure.com/mvishnukiran05`
- [x] Project: `Master Control Program`
- [x] Repos → New Repository → Name: `MCPDevOps01`
- [ ] Note down the new Repo ID after creation

---

## Phase 4 — Create Folder Structure in MCPDevOps01

- [ ] Create `terraform/` folder in the repo
- [ ] Create `pipelines/` folder in the repo

---

## Phase 5 — Push Terraform Files

- [ ] Push `main.tf` — with `backend "local" { path = "C:/terraform-state/mcp-devops01/terraform.tfstate" }`
- [ ] Push `variables.tf`
- [ ] Push `outputs.tf`
- [ ] Push `terraform.tfvars`

---

## Phase 6 — Push Pipeline File

- [ ] Push `azure-pipelines.yml` — pool: `MCP_VISH`, no backend ARM inputs on init

---

## Phase 7 — Create Build Pipeline (CI)

- [ ] Azure DevOps → Pipelines → New Pipeline
- [ ] Source: `MCPDevOps01` repo
- [ ] Select `azure-pipelines.yml`
- [ ] Save pipeline (do not run yet)
- [ ] Note down Pipeline ID

---

## Phase 8 — Run Pipeline

- [ ] Trigger pipeline manually (Run pipeline)
- [ ] Watch job pick up on VIDHYA agent
- [ ] Confirm `terraform init` succeeds (local backend)
- [ ] Confirm `terraform validate` passes
- [ ] Confirm `terraform plan` produces output
- [ ] Plan artifact published successfully
