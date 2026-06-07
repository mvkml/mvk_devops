# TDD-M01-002 — VIDHYA Agent Investigation & Configuration
**Project:** MCPDevOps01  
**Date:** 2026-06-07  
**Purpose:** Log of investigation into why VIDHYA agent was offline and steps to fix it

---

## Problem

Running `check_vidhya_agent_status.ps1` returned status **offline** for the VIDHYA agent in pool `MCP_VISH`.

---

## Investigation Steps

### Step 1 — Search for agent Windows service

```powershell
Get-Service | Where-Object { $_.Name -like "*vstsagent*" }
```

**Result:** No service found with that name.

---

### Step 2 — Broader service search

```powershell
Get-Service | Where-Object { $_.DisplayName -like "*Azure*" -or $_.DisplayName -like "*agent*" -or $_.Name -like "*agent*" }
```

**Result:** No Azure DevOps agent service found. Services found were unrelated:
- `AzureAttestService`
- `nvagent` (Network Virtualization)
- `SQLAgent$SQLEXPRESS`
- `UIFlowAgentLauncherService` (Power Automate)

---

### Step 3 — Search for agent installation folder

```powershell
Get-ChildItem "C:\", "D:\" -Recurse -Depth 3 -Filter "run.cmd" -ErrorAction SilentlyContinue | Select-Object FullName
```

**Result:** Found 4 agent instances:
```
C:\azagent\A1\run.cmd
C:\azagent\A2\run.cmd
C:\azagent\A3\run.cmd
C:\azagent\A4\run.cmd
```

---

### Step 4 — Check if agents are configured

```powershell
# Checked for .agent config file in each folder
C:\azagent\A1\.agent : NOT FOUND
C:\azagent\A2\.agent : NOT FOUND
C:\azagent\A3\.agent : NOT FOUND
C:\azagent\A4\.agent : NOT FOUND
```

**Root Cause:** The agent software was downloaded and extracted to `C:\azagent\A1` through `A4`
but `config.cmd` was never run. None of the 4 agents are configured or registered.

---

## Fix — Configure Agent A1 as VIDHYA

Run the following in PowerShell (**not** as Administrator):

```powershell
cd C:\azagent\A1
.\config.cmd
```

Answer the prompts as follows:

| Prompt | Answer |
|--------|--------|
| Server URL | `https://dev.azure.com/mvishnukiran05` |
| Authentication type | `PAT` |
| PAT | your PAT (runtime — do not store) |
| Agent pool | `MCP_VISH` |
| Agent name | `VIDHYA` |
| Work folder | press Enter (default `_work`) |
| Run as service? | `Y` |
| Service account | press Enter (default `NT AUTHORITY\NETWORK SERVICE`) |

After completion:
- Agent service is installed and started automatically
- VIDHYA appears as **online** in Azure DevOps → `MCP_VISH` pool
- Service name will be: `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`

---

## Verify After Configuration

```powershell
# Check service is running
Get-Service | Where-Object { $_.Name -like "*vstsagent*" } | Select-Object Name, Status

# Or run the check script
.\run_check_vidhya_agent_status.ps1 -Pat "your-pat"
```

Expected output: `Status: online`

---

## Windows Service Install — Correction

`svc.cmd install` does **not** exist on Windows (Linux only).
Files available in `C:\azagent\A1\`: `config.cmd`, `run.cmd`, `reauth.cmd`, `agent.zip`

### Attempt 1 — `AgentService.exe install` (FAILED)

Ran as Administrator:
```powershell
cd C:\azagent\A1
.\bin\AgentService.exe install
```

**Result:** Windows dialog appeared:
> "Windows Service Start Failure — Cannot start service from the command line or a debugger.
> A Windows Service must first be installed (using installutil.exe) and then started with the
> ServerExplorer, Windows Services Administrative tool or the NET START command."

**Diagnosis:** `AgentService.exe` is a Windows Service binary — it cannot be invoked directly
from the command line. This is not the correct install mechanism.

After this attempt, `Get-Service | Where-Object { $_.Name -like "*vstsagent*" }` returned
**no results** — service was never installed.

---

### Root Cause — Correct Fix

The service was never installed because `config.cmd` was run without Administrator.  
`AgentService.exe` cannot install itself when run directly from the command line.

**Correct fix:** Re-run `config.cmd` **as Administrator** — it handles service installation
internally via the SCM, not via `AgentService.exe` directly.

---

### Attempt 2 — Re-run config.cmd as Administrator (BLOCKED)

Ran `.\config.cmd` as Administrator in `C:\azagent\A1`.

**Result:**
```
Error reported in diagnostic logs.
    - C:\azagent\A1\_diag\Agent_20260607-175917-utc.log
Cannot configure the agent because it is already configured.
To reconfigure the agent, run 'config.cmd remove' or './config.sh remove' first.
```

**Diagnosis:** The `.agent` settings file was written during the first (non-admin) `config.cmd`
run. The tool refuses to overwrite it without an explicit remove step.

---

### Fix — Remove then Reconfigure (as Administrator)

```powershell
# Open PowerShell as Administrator
cd C:\azagent\A1

# Step 1: Remove existing registration (will prompt for PAT)
.\config.cmd remove

# Step 2: Reconfigure with admin so service install succeeds
.\config.cmd
```

Prompts for Step 2:

| Prompt | Answer |
|--------|--------|
| Server URL | `https://dev.azure.com/mvishnukiran05` |
| Authentication | `PAT` |
| PAT | enter at runtime |
| Agent pool | `MCP_VISH` |
| Agent name | `VIDHYA` |
| Work folder | Enter (default) |
| Run as service? | `Y` |
| SERVICE_SID_TYPE_UNRESTRICTED? | `N` (default) |
| Service account | `NT AUTHORITY\NETWORK SERVICE` (default) |
| Prevent immediate start? | `N` (default) |

**Outcome — SUCCESS:**
```
Granting file permissions to 'NT AUTHORITY\NETWORK SERVICE'.
Service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA successfully installed
Service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA successfully set recovery option
Service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA successfully set to delayed auto start
Service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA successfully configured
```

Service is installed and started. VIDHYA should now appear **online** in `MCP_VISH` pool.

---

## Notes

- `C:\azagent\A2`, `A3`, `A4` are unused — additional agent slots available if needed
- To auto-start on reboot (if not already set during config):
  ```powershell
  Set-Service -Name "vstsagent.mvishnukiran05.MCP_VISH.VIDHYA" -StartupType Automatic
  ```
