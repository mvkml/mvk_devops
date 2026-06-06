# TDD-B00-005 — Agent Status Check: VIDHYA in MCP_VISH Pool
**Version:** 20260604_130000_agent_status_check  
**Repository:** MCPBootstrap (Repository 0)  
**Type:** Investigation Report  
**Step:** Pre B0-8 — Verify agent before re-triggering pipeline

---

## Why This Check Was Done

Step B0-8 (Run MCPBootstrap pipeline) is blocked because no agent was available.

Before starting the self-hosted agent (Option A), we queried Azure DevOps via REST API to check:
- Is the VIDHYA agent still registered?
- Is it enabled?
- Has it successfully run jobs before?
- What is its current status?

---

## API Query Used

```
GET https://dev.azure.com/mvishnukiran05/_apis/distributedtask/pools/10/agents
    ?includeCapabilities=false
    &includeLastCompletedRequest=true
    &api-version=7.0
```

Pool ID `10` = `MCP_VISH`

---

## Findings

### Agent Details

| Property | Value | Meaning |
|---------|-------|---------|
| Agent Name | `VIDHYA` | Name registered in Azure DevOps |
| Agent ID | `9` | Unique ID assigned by Azure DevOps |
| Pool | `MCP_VISH` (ID: 10) | Self-hosted pool in this org |
| Status | **offline** | Agent software is not currently running |
| Enabled | `true` | Not disabled — ready to accept jobs once online |
| Version | `4.261.0` | Agent software version installed on machine |
| OS | `Microsoft Windows 10.0.26200` | Running on a Windows machine |
| Last Job Result | **succeeded** | Last job it ran completed successfully |
| Last Job Time | `2026-03-21 17:43:13 UTC` | Last active ~2.5 months ago |

---

## What the Findings Mean

### 1. Agent is registered and healthy

VIDHYA is properly registered with Azure DevOps. It has not been deleted, revoked, or disabled. No reconfiguration is needed.

### 2. Agent has successfully run jobs before

The last job it handled (Request ID: 2) completed with result `succeeded` on 2026-03-21. This confirms the agent software on the machine is working correctly.

### 3. Agent is simply not running right now

`Status: offline` does not mean broken. It means the agent process (`run.cmd`) is not currently active on the machine. The moment it is started, Azure DevOps will detect it and change the status to `online` within seconds.

```
VIDHYA agent process NOT running
  → Azure DevOps shows: offline
  → Pipelines cannot route jobs to it

Start run.cmd on the machine
  → Agent process starts
  → Connects to Azure DevOps
  → Azure DevOps shows: online (green)
  → Pipelines route jobs to VIDHYA
```

### 4. Nothing needs to be reconfigured

Since the agent was already registered and has run successfully before, we do NOT need to:
- Re-download the agent software
- Run `config.cmd` again
- Create a new pool
- Change any Azure DevOps settings

We only need to **start the agent process** on the machine where it is installed.

---

## What Needs to Be Done

### Step 1 — Find the agent installation folder

The agent is installed somewhere on the Windows machine. Run this in PowerShell to locate it:

```powershell
Get-ChildItem C:\ -Filter "run.cmd" -Recurse -Depth 4 -ErrorAction SilentlyContinue |
  Select-Object FullName
```

Common locations to check:
- `C:\agent\`
- `C:\azagent\`
- `C:\DevOpsAgent\`
- `C:\Users\{username}\agent\`

### Step 2 — Start the agent

```powershell
cd C:\agent        # replace with actual path found in Step 1
.\run.cmd
```

Expected output:
```
Scanning for tool capabilities.
Connecting to the server.
2026-06-04 13:00:00Z: Listening for Jobs
```

Leave the terminal open — closing it stops the agent.

### Step 3 — Verify online in Azure DevOps

```
Azure DevOps → Project Settings → Agent Pools → MCP_VISH → Agents tab
→ VIDHYA: Online (green dot)
```

### Step 4 — Update YAML files

Both pipeline YAML files currently point to Microsoft-hosted agents:

```yaml
pool:
  vmImage: ubuntu-latest    # ← this requires Microsoft-hosted agent (unavailable)
```

Change to self-hosted pool in both files:

**File 1:** `azure-pipelines-bootstrap.yml` in MCPBootstrap repository
```yaml
pool:
  name: MCP_VISH            # ← routes to VIDHYA agent on Windows machine
```

**File 2:** `azure-pipelines.yml` in MCPDevOps repository
```yaml
pool:
  name: MCP_VISH            # ← same pool — both pipelines share VIDHYA
```

### Step 5 — Re-trigger MCPBootstrap pipeline

Once VIDHYA is online and YAML is updated, trigger Build Pipeline ID 5 (`MCPBootstrap-CI`).

The job will route to VIDHYA and run `terraform apply` — creating:
- `rg-terraform-state` (Resource Group)
- `samcpterraformstate` (Storage Account)
- `tfstate` (Blob Container)

---

## Important Note — Windows Agent Running Terraform

Since VIDHYA runs on Windows, the pipeline will execute on Windows. This means:

| Concern | Detail |
|---------|--------|
| Terraform binary | Must be installed on the Windows machine and in PATH |
| Azure CLI | Must be installed on the Windows machine |
| Shell commands | Use PowerShell or CMD syntax — not bash |
| `azure-pipelines-bootstrap.yml` | May need `pwsh` steps instead of `bash` if any script steps exist |

Check that Terraform is available:
```powershell
terraform --version
az --version
```

If either is missing, install before triggering the pipeline.

---

## Summary

| Check | Result |
|-------|--------|
| Agent registered in Azure DevOps | ✅ Yes |
| Agent enabled | ✅ Yes |
| Agent has run jobs successfully | ✅ Yes (last: 2026-03-21, succeeded) |
| Agent online right now | ❌ No — process not running |
| Needs reconfiguration | ❌ No — just start run.cmd |
| Terraform installed on machine | ⚠️ Verify before triggering pipeline |

**Conclusion:** VIDHYA is healthy and reusable. No setup needed. Start `run.cmd`, update YAML to `pool: name: MCP_VISH`, and Step B0-8 can proceed.

---

## Related Documents

- `TDD-B00-004_pipeline_run_blocker.md` — Why Step B0-8 was blocked
- `topic_agent_option5_developer_machine.md` — Developer machine agent explained
- `CHECKLIST-B00-003_20260604_120000_b08_blocked.md` — Snapshot when blocker was identified
