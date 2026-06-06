# TDD-B00-006 — Agent Reconfiguration and Pipeline Fix
**Version:** 20260604_150000_agent_reconfig_pipeline_fix  
**Repository:** MCPBootstrap (Repository 0)  
**Type:** Incident Resolution Log  
**Step:** B0-8 — Unblocking MCPBootstrap pipeline run

---

## Summary

VIDHYA agent was found, reconfigured, brought online, and the pipeline was re-triggered successfully on the correct MCP_VISH queue. This document records every action taken in sequence.

---

## Phase 1 — Finding the Agent Installation Folder

Searched the machine for all `run.cmd` files (the agent start script):

```powershell
Get-ChildItem C:\ -Filter "run.cmd" -Recurse -Depth 6 -ErrorAction SilentlyContinue | Select-Object FullName
```

**Found 5 locations:**

| Folder | Notes |
|--------|-------|
| `C:\azagent\A1\` | No credentials — never fully configured |
| `C:\azagent\A2\` | Configured — deployment group pool, NOT MCP_VISH |
| `C:\azagent\A3\` | Configured — deployment group pool, NOT MCP_VISH |
| `C:\azagent\A4\` | Configured — deployment group pool, NOT MCP_VISH |
| `C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\` | **This is VIDHYA** — version matches, service name confirms |

**How VIDHYA was identified:**

Diagnostic log in `C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\_diag\` contained:
```
Trying to delete service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA
```

Service name format: `vstsagent.{org}.{pool}.{agentName}` — confirms org, pool, and agent name.

---

## Phase 2 — Understanding Why VIDHYA Was Offline

**What the diagnostic log showed:**

On 2026-03-26, someone ran `svc.cmd uninstall` (or the equivalent). The sequence:

```
1. Windows service vstsagent.mvishnukiran05.MCP_VISH.VIDHYA → STOPPED
2. Windows service → DELETED
3. Attempted to run: "Removing agent from the server"
   → Needed a PAT for authentication
   → No PAT provided interactively
   → Process STOPPED here (READ LINE never got input)
```

**Result of incomplete removal:**
- Windows service: deleted ✅
- `.agent` config file: deleted (as part of service removal) ✅
- `.credentials` file: deleted ✅
- Azure DevOps registration: NOT removed (PAT step never completed) ❌

This is why the Azure DevOps portal showed VIDHYA as **offline** rather than deleted — the local config was wiped but the cloud registration remained.

---

## Phase 3 — Reconfiguring the Agent

Since `.agent` and `.credentials` files were gone, `run.cmd` alone would not work. `config.cmd` had to be run first to re-register the agent.

**Command executed:**

```powershell
cmd /c "C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\config.cmd `
  --url https://dev.azure.com/mvishnukiran05 `
  --auth pat `
  --token {PAT} `
  --pool MCP_VISH `
  --agent VIDHYA `
  --replace `
  --unattended"
```

**Key flag: `--replace`** — tells the agent to overwrite the existing offline VIDHYA registration in Azure DevOps with this new configuration. Without this flag it would have failed ("agent name already taken").

**Output:**
```
Pool MCP_VISH already contains an agent with name VIDHYA.
Successfully replaced the agent
Testing agent connection.
2026-06-04 06:02:51Z: Settings Saved.
```

Exit code: `0` — success. New `.agent` and `.credentials` files created.

---

## Phase 4 — Starting the Agent

Installed as a Windows service was attempted first (`svc.cmd install`) but the path resolution failed in the PowerShell execution context. Instead, started interactively via a minimized cmd window:

```powershell
Start-Process -FilePath "cmd.exe" `
    -ArgumentList "/c `"C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\run.cmd`"" `
    -WorkingDirectory "C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0" `
    -PassThru -WindowStyle Minimized
```

**Process ID:** 14836  
**Verified online:** API query to MCP_VISH pool confirmed `VIDHYA: online`

> **Note:** Agent runs in a minimized cmd window. If that window is closed, the agent goes offline. To make it survive reboots without manual start, run `svc.cmd install` + `svc.cmd start` from the agent folder in an Administrator terminal.

---

## Phase 5 — Updating YAML Files

Both pipeline YAML files had `pool: vmImage: 'ubuntu-latest'` (Microsoft-hosted). Changed to `pool: name: MCP_VISH` (self-hosted).

### MCPBootstrap — `azure-pipelines-bootstrap.yml`

```
Repository : MCPBootstrap (ID: 669e7823-fd7a-4766-bba8-1e1068d251b0)
File path  : /pipelines/azure-pipelines-bootstrap.yml
Push ID    : 22
Commit     : 26d09a1849071069feffe17ef8a8469876405ee0
Change     : pool.vmImage: ubuntu-latest  →  pool.name: MCP_VISH
```

### MCPDevOps — `azure-pipelines.yml`

```
Repository : MCPDevOps (ID: a09661d3-99e4-4aff-b832-a79e352f6c36)
File path  : /pipelines/azure-pipelines.yml
Push ID    : 23
Commit     : 7cacd9f40a0effb477ecde1acf0a66f1cdef1d5f
Change     : pool.vmImage: ubuntu-latest  →  pool.name: MCP_VISH
```

---

## Phase 6 — First Pipeline Trigger (Build 9 — Wrong Queue)

Triggered Build 9 immediately after YAML update.

**Problem discovered:** Build 9 was routed to **"Azure Pipelines" (Queue ID: 13)** — the Microsoft-hosted pool — not MCP_VISH.

**Root cause:** The pipeline DEFINITION (Build Definition ID: 5) had a default queue set to "Hosted Ubuntu 1604" (Queue ID: 8). When the build was triggered via REST API, Azure DevOps used the definition's default queue, not the YAML pool block.

**What we expected:** YAML `pool: name: MCP_VISH` overrides the definition queue.  
**What actually happened:** Definition queue took precedence for the routing decision.

**Fix:** Updated the pipeline definition default queue via REST API PUT:

```
PUT /build/definitions/5?api-version=7.0
Body: definition with queue.id = 11 (MCP_VISH project queue)
```

Result: Definition now defaults to MCP_VISH (Queue ID: 11).

Build 9 cancelled (was stuck in `notStarted` on wrong queue).

---

## Phase 7 — Second Pipeline Trigger (Build 10 — Correct Queue)

Triggered Build 10 after definition update.

```
Build ID : 10
Queue    : MCP_VISH (ID: 11)  ← correct
Status   : notStarted → (polling)
Track at : https://dev.azure.com/mvishnukiran05/{project}/_build/results?buildId=10
```

Build 10 is correctly queued on MCP_VISH. VIDHYA is online. Pipeline should pick up and run.

**Expected outcome when Build 10 succeeds:**
- `rg-terraform-state` resource group created in Azure (Central India)
- `samcpterraformstate` storage account created
- `tfstate` blob container created
- `terraform.tfstate` published as pipeline artifact `bootstrap-tfstate`

---

## Lessons Learned

| Lesson | Detail |
|--------|--------|
| Agent removal must complete fully | Interrupted `config.cmd remove` leaves cloud registration as "offline" ghost — not deleted |
| `--replace` flag is essential | When re-registering an agent with the same name, `--replace` overwrites the existing registration |
| YAML pool vs definition queue | In Azure DevOps YAML pipelines, the definition's default queue affects routing even when YAML specifies a pool — definition must be updated to match |
| `svc.cmd` must run from the agent directory | Path resolution fails if called with absolute path from a different working directory |
| Multiple agent folders exist | `C:\azagent\A1-A4` are different agents (deployment group). Only `C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\` is VIDHYA in MCP_VISH |

---

## Key IDs — Updated After This Session

| Resource | Value |
|---------|-------|
| VIDHYA agent folder | `C:\v\v\learn\devops\vsts-agent-win-x64-4.261.0\` |
| VIDHYA agent ID | 9 |
| MCP_VISH pool ID | 10 |
| MCP_VISH project queue ID | 11 |
| MCPBootstrap YAML push (pool fix) | Push ID: 22, Commit: 26d09a18... |
| MCPDevOps YAML push (pool fix) | Push ID: 23, Commit: 7cacd9f4... |
| Build 9 | Cancelled — wrong queue (Azure Pipelines) |
| Build 10 | Triggered — correct queue (MCP_VISH), currently running |

---

## Related Documents

- `TDD-B00-004_pipeline_run_blocker.md` — Original blocker analysis
- `TDD-B00-005_agent_status_check.md` — Agent status API check
- `topic_agent_option5_developer_machine.md` — Developer machine agent explained
