# NOTE-004 — Pipeline Pool: Self-Hosted Agent (MCP_VISH)
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline — `001_RG_MCPDevOps01.yml`

---

## What This Configuration Does

```yaml
pool:
  name: 'MCP_VISH'
```

Tells Azure DevOps to run all pipeline jobs on the **MCP_VISH** agent pool,
which contains the **VIDHYA** self-hosted agent (this machine).

---

## Self-Hosted vs Microsoft-Hosted

| | Self-Hosted (`name: MCP_VISH`) | Microsoft-Hosted (`vmImage: ubuntu-latest`) |
|---|---|---|
| Machine | Your own machine (VIDHYA) | Azure-managed VM |
| Cost | Free (your hardware) | Consumes pipeline minutes |
| State | Persists between runs | Wiped after every run |
| Terraform state | Stays on disk (`C:\terraform-state\`) | Lost after run |
| Software | Whatever is installed | Pre-installed toolset |
| Speed | Depends on your machine | Consistent |

---

## Why MCP_VISH for This Project

The local Terraform backend (`backend "local"`) stores `terraform.tfstate` at:
```
C:\terraform-state\mcp-devops01\terraform.tfstate
```

This path only exists on the VIDHYA machine. If the pipeline ran on a Microsoft-hosted
agent, the state file would not be there and `terraform init` would fail.

Self-hosted agent + local backend = state file always available across runs.

---

## Microsoft-Hosted Alternative (for reference)

```yaml
pool:
  vmImage: 'ubuntu-latest'
```

Used in MCPDevOps (old project) with Azure Blob Storage backend.
Not suitable for MCPDevOps01 because of the local state file dependency.

---

## How Azure DevOps Picks the Agent

1. Pipeline job is queued
2. Azure DevOps looks at pool `MCP_VISH`
3. Finds VIDHYA agent — checks if **online** and **not busy**
4. Assigns the job to VIDHYA
5. If VIDHYA is offline → job stays **Queued** indefinitely

Always verify VIDHYA is online before running the pipeline.

---

## Verify VIDHYA is Online

```powershell
Get-Service -Name "vstsagent.mvishnukiran05.MCP_VISH.VIDHYA" | Select-Object Name, Status
```

Or: Azure DevOps → Organization Settings → Agent pools → MCP_VISH → Agents tab.
