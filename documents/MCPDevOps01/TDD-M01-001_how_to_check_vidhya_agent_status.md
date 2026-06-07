# TDD-M01-001 — How to Check VIDHYA Agent Status
**Project:** MCPDevOps01  
**Date:** 2026-06-07  
**Purpose:** Reference for checking whether the VIDHYA self-hosted agent is online/enabled before running a pipeline

---

## Agent Details

| Item | Value |
|------|-------|
| Agent Name | `VIDHYA` |
| Agent Pool | `MCP_VISH` |
| Org | `mvishnukiran05` |
| Type | Self-hosted (developer machine) |

---

## Option 1 — Azure DevOps Portal (quickest)

1. Go to `https://dev.azure.com/mvishnukiran05`
2. **Organization Settings** (bottom-left gear icon)
3. **Agent pools** → `MCP_VISH`
4. **Agents** tab → look for VIDHYA

| Status | Meaning |
|--------|---------|
| Green dot — Online | Agent is running and ready to accept jobs |
| Grey dot — Offline | Agent service is stopped on the VIDHYA machine |

---

## Option 2 — PowerShell REST API

```powershell
$pat = "YOUR-PAT"
$org = "mvishnukiran05"
$headers = @{ Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$pat")) }

# Get all pools to find MCP_VISH pool ID
$pools = Invoke-RestMethod "https://dev.azure.com/$org/_apis/distributedtask/pools?api-version=7.1" -Headers $headers
$pool = $pools.value | Where-Object { $_.name -eq "MCP_VISH" }

# Get agents in that pool
$agents = Invoke-RestMethod "https://dev.azure.com/$org/_apis/distributedtask/pools/$($pool.id)/agents?includeCapabilities=false&api-version=7.1" -Headers $headers
$agents.value | Select-Object name, status, enabled, version
```

Expected output:

| name | status | enabled | version |
|------|--------|---------|---------|
| VIDHYA | online / offline | True / False | x.x.x |

---

## If VIDHYA is Offline — How to Start It

On the VIDHYA machine, open PowerShell as Administrator:

```powershell
# Start the agent service
Start-Service -Name "vstsagent.mvishnukiran05.MCP_VISH.VIDHYA"

# Or run the agent interactively
cd C:\agent   # wherever the agent was installed
.\run.cmd
```

---

## When to Check This

- Before triggering any MCPDevOps01 pipeline run
- If a pipeline job stays in "Queued" state and never starts
- After a reboot of the VIDHYA machine (service may not auto-start)
