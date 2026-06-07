# Worklog — Dev DevOps Agent
**Date:** 2026-06-07
**Subject:** MCPDevOps01 — Build Pipeline Planning (Local State on Agent)

## Summary
Session focused on planning the MCPDevOps01 repository and CI/CD build pipeline.
Key architectural decision: switch from Azure Blob Storage remote backend to local
Terraform state file stored on the VIDHYA self-hosted agent machine.

Also restored Claude memory from ARK backup after project folder was moved to
`C:\git\102_cicd\devops`.

## Decisions Made

### Backend Change — Local State on Agent
- **Old (MCPDevOps):** `backend "azurerm"` → Azure Blob Storage (`mcptfstate2ea7f68f`)
- **New (MCPDevOps01):** `backend "local"` → `C:/terraform-state/mcp-devops01/terraform.tfstate`
- **Reason:** VIDHYA is a dedicated self-hosted agent; local state is simpler and avoids
  dependency on the bootstrap storage account.

### Agent Pool Change
- **Old:** `vmImage: 'ubuntu-latest'` (Microsoft-hosted)
- **New:** `name: 'MCP_VISH'` (VIDHYA self-hosted)

### Files Updated (local devops repo)
- `files/main.tf` — backend changed from azurerm to local
- `files/azure-pipelines.yml` — pool changed to MCP_VISH; init task simplified (no backend ARM inputs)

## Steps Planned for MCPDevOps01

1. Create repo `MCPDevOps01` in Azure DevOps
2. Create folder structure (`terraform/`, `pipelines/`)
3. Push Terraform files — `main.tf` with `backend "local"` path `C:/terraform-state/mcp-devops01/terraform.tfstate`
4. Push `azure-pipelines.yml` — pool: MCP_VISH, simplified init
5. Create Build Pipeline (CI) linked to MCPDevOps01 repo
6. Create state directory on VIDHYA: `C:\terraform-state\mcp-devops01\`
7. Run pipeline — terraform plan on VIDHYA

## Reused Infrastructure
- Variable Group: `terraform-secret-vars` (ID: 1) — no change needed
- Service Connection: `azure-sc-terraform` (ID: `4ed845d8-fd5c-4b3f-b606-2a0a70e6e8f6`) — no change needed
- Agent Pool: `MCP_VISH` (VIDHYA machine)

## Progress Update — 2026-06-07 (later session)

### Phase 1 — VIDHYA Agent: COMPLETE

After multiple failed attempts, VIDHYA agent is now online in pool `MCP_VISH`.

**What failed:**
- `config.cmd` without admin → service install failed (needs Administrator)
- `.\bin\AgentService.exe install` → Windows dialog rejected (binary cannot self-install)
- `.\config.cmd` as admin → blocked because `.agent` file already existed

**What worked:**
1. `.\config.cmd remove` — cleared previous registration
2. `.\config.cmd` as Administrator — full reconfiguration
3. Service account: `NT AUTHORITY\NETWORK SERVICE`
4. SERVICE_SID_TYPE_UNRESTRICTED: N (default)
5. Service installed: `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`
6. VIDHYA confirmed online in Azure DevOps → MCP_VISH pool

### Phase 2 — Create State Directory on VIDHYA: NEXT

```powershell
New-Item -ItemType Directory -Force -Path "C:\terraform-state\mcp-devops01"
```

### Pending
- Phase 2: Create `C:\terraform-state\mcp-devops01\` on VIDHYA machine
- Phase 3–8: Create MCPDevOps01 repo, push files, create and run pipeline
- PAT at runtime for Azure DevOps REST API calls
- ARM_CLIENT_SECRET at runtime for Terraform auth

## Document Path
`C:\git\102_cicd\devops\documents\MCPDevOps01\` — populated with TDDs and CHECKLISTs
