# CHECKLIST-M01-001 — VIDHYA Agent Configuration
**Project:** MCPDevOps01  
**Date:** 2026-06-07  
**Status:** COMPLETE

---

## Steps Completed

| Step | Description | Result |
|------|-------------|--------|
| 1 | Run `.\config.cmd` in `C:\azagent\A1` | Done |
| 2 | Enter server URL: `https://dev.azure.com/mvishnukiran05` | Done |
| 3 | Authentication type: PAT | Done |
| 4 | Enter PAT | Authenticated |
| 5 | Enter agent pool: `MCP_VISH` | Done |
| 6 | Enter agent name: `VIDHYA` | Done — replaced existing registration |
| 7 | Scanning capabilities + connecting to server | Done |
| 8 | Replace existing VIDHYA agent? → `Y` | Successfully replaced |
| 9 | Work folder: `_work` | Done |
| 10 | Settings Saved | Done — agent registered with Azure DevOps |
| 11 | Run as service? → `Y` | **FAILED — needs Administrator** |

---

## Error Encountered

```
Error reported in diagnostic logs.
    - C:\azagent\A1\_diag\Agent_20260607-171117-utc.log
Needs Administrator privileges to install service
```

**Root Cause:** `config.cmd` was run without Administrator privileges. Installing a Windows
service requires an elevated session.

---

## Attempt 2 — AgentService.exe install (FAILED)

Ran as Administrator:
```powershell
cd C:\azagent\A1
.\bin\AgentService.exe install
```

**Result:** Windows dialog:
> "Windows Service Start Failure — Cannot start service from the command line or a debugger."

Followed by check:
```powershell
Get-Service | Where-Object { $_.Name -like "*vstsagent*" }
```
**Result:** No service found. Service was never installed.

**Diagnosis:** `AgentService.exe` is a Windows Service binary — running it directly from the
command line triggers the SCM rejection dialog. It cannot self-install this way.

---

## Attempt 3 — Re-run config.cmd as Administrator (BLOCKED)

Ran `.\config.cmd` as Administrator.

**Error:**
```
Cannot configure the agent because it is already configured.
To reconfigure the agent, run 'config.cmd remove' or './config.sh remove' first.
Diagnostic log: C:\azagent\A1\_diag\Agent_20260607-175917-utc.log
```

**Diagnosis:** `.agent` file from the first (non-admin) run is still present.
Must remove before reconfiguring.

---

## Fix — Remove then Reconfigure as Administrator

```powershell
# Administrator PowerShell
cd C:\azagent\A1
.\config.cmd remove    # prompts for PAT to deregister from Azure DevOps
.\config.cmd           # full reconfiguration — answer same prompts, service Y
```

---

## Attempt 4 — config.cmd remove + config.cmd as Administrator (IN PROGRESS)

| Step | Prompt | Answer |
|------|--------|--------|
| 1 | `.\config.cmd remove` | Done — deregistered |
| 2 | Server URL | `https://dev.azure.com/mvishnukiran05` |
| 3 | Authentication type | `PAT` |
| 4 | PAT | Authenticated |
| 5 | Agent pool | `MCP_VISH` |
| 6 | Agent name | `VIDHYA` |
| 7 | Work folder | Enter (default) |
| 8 | Run as service? | `Y` |
| 9 | Enable SERVICE_SID_TYPE_UNRESTRICTED? | `N` (default) |
| 10 | User account for service | `NT AUTHORITY\NETWORK SERVICE` (default) |
| 11 | Granting file permissions | Done |
| 12 | Service installed | **SUCCESS** — `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA` |
| 13 | Recovery option set | Done |
| 14 | Delayed auto start configured | Done |
| 15 | Prevent service starting immediately? | `N` (default — start now) |

**Service name:** `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`

---

## Verification

- [x] `Get-Service | Where-Object { $_.Name -like "*vstsagent*" }` → Status: Running
- [x] VIDHYA confirmed **online** in Azure DevOps → `MCP_VISH` pool
