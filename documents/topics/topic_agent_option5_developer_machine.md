# Topic: Agent Pool — Option 5: Self-Hosted Agent on Developer Machine
**Category:** Azure DevOps Agent Pools  
**Series:** Agent Pool Options (5 of 5)  
**Related Overview:** `topic_agent_pools_real_world.md`

---

## What Is a Developer Machine Agent?

A **developer machine agent** is the Azure DevOps agent software installed and run manually on a developer's personal laptop or desktop. It is the simplest possible self-hosted agent setup — no cloud infrastructure, no automation, no scaling.

This is what our `VIDHYA` agent in pool `MCP_VISH` is.

---

## How It Works

```
Developer opens terminal on their machine
  → Navigates to agent folder (e.g., C:\agent\)
  → Runs: .\run.cmd   (Windows) or ./run.sh  (Linux/macOS)
  → Agent registers with Azure DevOps pool
  → Agent listens for jobs

Pipeline triggered in Azure DevOps
  → Azure DevOps sees VIDHYA agent is online
  → Routes job to VIDHYA
  → Job runs on developer's machine
  → Job completes → agent goes back to listening

Developer closes terminal / machine sleeps
  → Agent goes offline
  → Azure DevOps marks VIDHYA as offline
  → Any queued jobs wait indefinitely (or fail if timeout set)
```

---

## Our Setup — VIDHYA Agent

| Property | Value |
|---------|-------|
| Agent Name | `VIDHYA` |
| Agent ID | 9 |
| Pool Name | `MCP_VISH` |
| Org Pool ID | 10 |
| Project Queue ID | 11 |
| Current Status | **Offline** (agent service not running) |
| Machine | Developer's Windows machine |

---

## How the Agent Was Originally Registered

When the agent was first set up, these steps were followed:

```powershell
# 1. Downloaded agent package from Azure DevOps
# 2. Extracted to a folder (e.g., C:\agent\ or C:\azagent\)
# 3. Ran configuration:
.\config.cmd `
  --url https://dev.azure.com/mvishnukiran05 `
  --auth pat `
  --token {PAT} `
  --pool MCP_VISH `
  --agent VIDHYA `
  --unattended

# 4. Agent registered → appeared in Azure DevOps pool as "VIDHYA"
# 5. To run interactively (not as a service):
.\run.cmd
```

Unlike Option 4 (permanent VM), the agent was **not installed as a system service** — it must be started manually each time.

---

## How to Start the Agent Now (to Unblock Step B0-8)

### Step 1 — Find the agent installation folder

Look in common locations:

```powershell
# Search for run.cmd in common locations
Get-ChildItem C:\ -Filter "run.cmd" -Recurse -Depth 4 -ErrorAction SilentlyContinue |
  Select-Object FullName
```

Common folders:
- `C:\agent\`
- `C:\azagent\`
- `C:\DevOpsAgent\`
- `C:\Users\{username}\agent\`

### Step 2 — Start the agent

```powershell
cd C:\agent        # replace with actual path
.\run.cmd
```

You will see:
```
Scanning for tool capabilities.
Connecting to the server.
2026-06-04 12:00:00Z: Listening for Jobs
```

**Leave this terminal open.** The agent runs in the foreground — closing the terminal stops the agent.

### Step 3 — Verify agent is online in Azure DevOps

```
Azure DevOps → Project Settings → Agent Pools → MCP_VISH → Agents
→ VIDHYA should show status: Online (green dot)
```

### Step 4 — Update YAML to use MCP_VISH pool

The current YAML uses `vmImage: ubuntu-latest` (Microsoft-hosted). Change to:

```yaml
# azure-pipelines-bootstrap.yml (MCPBootstrap repo)
pool:
  name: MCP_VISH        # self-hosted pool — routes to VIDHYA agent
```

```yaml
# azure-pipelines.yml (MCPDevOps repo)
pool:
  name: MCP_VISH        # same pool — both pipelines use VIDHYA
```

### Step 5 — Re-trigger the pipeline

Once YAML is updated and VIDHYA is online, trigger the pipeline — it will route to VIDHYA and run immediately.

---

## What Runs on the Developer Machine

When a pipeline job routes to VIDHYA, every step in the YAML runs as a process on the developer's machine:

```
terraform init    → runs on C:\agent\_work\{id}\...
terraform validate → runs on C:\agent\_work\{id}\...
terraform apply   → runs on C:\agent\_work\{id}\...
                   → creates Azure resources (rg-terraform-state etc.)
```

The agent uses a `_work` subfolder inside the agent directory as the workspace. Each job gets a numbered subdirectory.

---

## Limitations of Developer Machine Agent

| Limitation | Impact |
|-----------|--------|
| Agent goes offline when machine sleeps or reboots | Pipeline waits indefinitely |
| Agent goes offline when developer closes terminal | Pipeline fails or waits |
| Only 1 job at a time | No parallelism |
| Developer's machine performance | Slow builds if machine is under load |
| Tools must be installed on developer's machine | `terraform`, `az` CLI must be present |
| Not suitable for team pipelines | Only one person's machine — shared pipelines unreliable |
| No clean environment | Leftover files from previous runs accumulate in `_work` folder |

---

## Developer Machine vs Permanent VM (Option 4)

| | Developer Machine (Option 5) | Permanent VM (Option 4) |
|-|------------------------------|------------------------|
| Availability | When developer is working | 24/7 |
| Start method | Manual (`.\run.cmd`) | Automatic (system service) |
| Survives reboot | No | Yes |
| Cost | Free (no extra Azure cost) | VM cost (~$70-100/month) |
| Suitable for | Learning, personal projects | Production, teams |
| Environment cleanliness | Accumulates state | Can be automated |

---

## Why This Is Acceptable for Our Project

Our MCPDevOps project is a **learning environment**:
- Pipelines run rarely (not on every commit)
- Only one developer running the project
- Cost of a permanent VM or paid parallel jobs is not justified
- VIDHYA being offline between sessions is acceptable — we start it when we need it

This is the correct approach for a learning/personal project. The other options (1-4) are chosen when the project scales to a team or production environment.

---

## Common Issues and Fixes

| Issue | Cause | Fix |
|-------|-------|-----|
| Agent shows Offline in Azure DevOps | `.\run.cmd` not running | Navigate to agent folder and run `.\run.cmd` |
| `run.cmd` not found | Wrong folder | Search with `Get-ChildItem C:\ -Filter run.cmd -Recurse -Depth 4` |
| Pipeline still uses ubuntu-latest | YAML not updated | Change `vmImage: ubuntu-latest` to `name: MCP_VISH` |
| Job fails: tool not found | `terraform` or `az` not in PATH | Install Terraform and Azure CLI on the developer machine |
| Agent disconnects mid-job | Machine sleep / screen lock | Disable sleep during pipeline run (or install as service) |

---

## Install Agent as a Windows Service (Optional Upgrade)

To make VIDHYA survive reboots without manual start:

```powershell
cd C:\agent    # agent folder
.\svc.cmd install
.\svc.cmd start
```

This installs the agent as a Windows service that:
- Starts automatically on boot
- Runs in the background (no terminal needed)
- Shows in Windows Services as `vstsagent.mvishnukiran05.MCP_VISH.VIDHYA`

To stop the service:
```powershell
.\svc.cmd stop
```

---

## Summary — All 5 Options at a Glance

| Option | Type | Scales | Private Network | Cost | Best For |
|--------|------|--------|----------------|------|---------|
| 1 — Microsoft-hosted (paid) | Cloud VM per job | Buy more slots | No | $40/slot/month | Small-medium teams |
| 2 — Azure VMSS | Cloud VM auto-scale | Automatic | Yes (VNet) | Pay per VM time | Large enterprises |
| 3 — AKS + KEDA | Container per job | Automatic | Yes (VNet) | Pay per pod time | Cloud-native / AKS teams |
| 4 — Permanent self-hosted VM | Dedicated VM 24/7 | Manual (add VMs) | Yes (any network) | VM cost 24/7 | Regulated industries |
| 5 — Developer machine | Developer's laptop | No | Depends | Free | Learning / personal |

---

## Related Topics

- `topic_agent_pools_real_world.md` — Overview comparison of all 5 options
- `topic_agent_option1_microsoft_hosted.md` — Microsoft-hosted agents
- `topic_agent_option2_vmss.md` — Azure VMSS agent pool
- `topic_agent_option3_aks_keda.md` — AKS + KEDA containerized agents
- `topic_agent_option4_selfhosted_permanent.md` — Permanent self-hosted VM agents
