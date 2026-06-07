# NOTE-001 — Azure DevOps Self-Hosted Agent Install on Windows
**Date:** 2026-06-07  
**Learned from:** VIDHYA agent configuration (MCPDevOps01)

---

## The Right Way — First Time

Always open PowerShell **as Administrator** before running `config.cmd`.

```powershell
# Administrator PowerShell
cd C:\azagent\A1
.\config.cmd
```

If you run without admin, settings save but the Windows service install fails silently.

---

## Prompt Answers (standard)

| Prompt | Answer |
|--------|--------|
| Server URL | `https://dev.azure.com/<org>` |
| Authentication | `PAT` |
| Agent pool | your pool name |
| Agent name | your agent name |
| Work folder | Enter (default `_work`) |
| Run as service? | `Y` |
| SERVICE_SID_TYPE_UNRESTRICTED? | `N` (default — sufficient for standard use) |
| Service account | Enter (default `NT AUTHORITY\NETWORK SERVICE`) |
| Prevent immediate start? | `N` (default — start now) |

---

## What Does NOT Work on Windows

| Command | Why it fails |
|---------|-------------|
| `.\svc.cmd install` | Linux only — file does not exist on Windows |
| `.\bin\AgentService.exe install` | Service binary cannot self-install from command line — Windows SCM dialog appears |
| `.\config.cmd` (without admin) | Settings save but service install fails — "Needs Administrator" |
| `.\config.cmd` (after previous run) | Blocked — "already configured" — must remove first |

---

## If Already Configured (needs redo)

```powershell
# Administrator PowerShell
cd C:\azagent\A1
.\config.cmd remove   # deregisters from Azure DevOps, clears .agent file (needs PAT)
.\config.cmd          # full fresh setup
```

---

## Verify After Install

```powershell
Get-Service | Where-Object { $_.Name -like "*vstsagent*" } | Select-Object Name, Status
```

Expected service name format: `vstsagent.<org>.<pool>.<agentname>`  
Example: `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`

---

## Summary — Lessons Learned

1. **Run as Administrator from the start** — saves all the failed-attempt cycles
2. **`config.cmd` handles everything** — do not use `AgentService.exe` directly
3. **Remove before redo** — `config.cmd remove` clears the state cleanly
4. **Default answers are correct** — SID type N, NETWORK SERVICE, start immediately
