---
name: NOTE-015_verify_agent_online
description: How to verify VIDHYA self-hosted agent is online in Azure DevOps pool MCP_VISH
metadata:
  type: reference
---

# NOTE-015 — How to Verify VIDHYA Agent is Online
**Date:** 2026-06-08  
**Context:** MCPDevOps01 — confirming self-hosted agent is up before running a pipeline

---

## Two Ways to Check

### Option 1 — Azure DevOps Portal

1. Go to: `https://dev.azure.com/mvishnukiran05/Master%20Control%20Program`
2. Navigate to: **Project Settings → Agent pools → MCP_VISH**
3. Click the **Agents** tab
4. Look for `VIDHYA` — status should show a **green dot (Online)**

| Status | Meaning |
|--------|---------|
| Green dot — Online | Agent is running, ready to pick up jobs |
| Grey dot — Offline | Service stopped or machine is off |
| Red — Error | Agent registered but faulted |

---

### Option 2 — PowerShell on VIDHYA Machine

```powershell
Get-Service -Name 'vstsagent.mvishnukiran05.MCP_VISH.VIDHYA'
```

Expected output when running:
```
Status   Name                         DisplayName
------   ----                         -----------
Running  vstsagent.mvishnukira...     Azure Pipelines Agent (MCP_VISH.VIDHYA)
```

If `Status` is `Stopped`, start it:
```powershell
Start-Service -Name 'vstsagent.mvishnukiran05.MCP_VISH.VIDHYA'
```

---

## Agent Details

| Property | Value |
|----------|-------|
| Agent name | `VIDHYA` |
| Pool | `MCP_VISH` |
| Organisation | `mvishnukiran05` |
| Project | `Master Control Program` |
| Windows service name | `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA` |
| Service account | `NT AUTHORITY\NETWORK SERVICE` |

---

## Why This Matters

Pipeline `001_RG_MCPDevOps01` uses `pool: name: 'MCP_VISH'`.  
If VIDHYA is offline, the pipeline job will sit in **Queued** state indefinitely — it will not fail, it will just wait.

Check agent status first whenever a pipeline job does not start within ~30 seconds of being triggered.

---

## Related

- [[NOTE-001_azure_devops_agent_windows_install]] — how to install/reconfigure the agent
- [[NOTE-004_pipeline_pool_self_hosted]] — why MCP_VISH must be self-hosted
