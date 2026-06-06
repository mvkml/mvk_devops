# Topic: Agent Pool — Option 4: Permanent Self-Hosted Agents on Dedicated VMs
**Category:** Azure DevOps Agent Pools  
**Series:** Agent Pool Options (4 of 5)  
**Related Overview:** `topic_agent_pools_real_world.md`

---

## What Is a Permanent Self-Hosted Agent?

A **permanent self-hosted agent** is a dedicated VM (or physical machine) that runs the Azure DevOps agent service **24/7 continuously**. Unlike VMSS or AKS where agents are created and destroyed per job, this VM is always on, always registered, always ready.

The agent service starts automatically when the machine boots and keeps listening for pipeline jobs indefinitely.

---

## How It Works — Step by Step

```
VM provisioned (once, manually or via Terraform)
  → Azure DevOps agent software installed
  → Agent registered with Azure DevOps pool
  → Agent service starts → runs continuously

Pipeline job queued
  → Agent detects job (already registered and waiting)
  → Job starts immediately — no spin-up delay
  → Job runs on the VM
  → Job completes
  → Agent goes back to listening — VM stays running
  → Next job picks up within seconds
```

No provisioning, no deallocation — the VM is always there.

---

## Architecture Diagram

```
Your Azure Subscription (or on-premises datacenter)

  ┌─────────────────────────────────────┐
  │  VM: agent-vm-001  (running 24/7)   │
  │  ├── Azure DevOps Agent Service     │
  │  ├── Terraform 1.7.0                │
  │  ├── Azure CLI 2.x                  │
  │  ├── Docker                         │
  │  └── Internal tools / certificates  │
  └─────────────────────────────────────┘
        │  registered with
        ▼
  Azure DevOps Agent Pool: "production-agents"
        │  picks up jobs from
        ▼
  Pipeline Queue
```

For high availability or parallelism, multiple VMs register to the same pool:

```
Pool: "production-agents"
  ├── agent-vm-001  [idle — ready]
  ├── agent-vm-002  [running job A]
  └── agent-vm-003  [running job B]
```

---

## Installation — Step by Step

### On the VM (Linux):

```bash
# 1. Create agent directory
mkdir /agent && cd /agent

# 2. Download agent software
curl -fsSL https://vstsagentpackage.azureedge.net/agent/3.236.0/vsts-agent-linux-x64-3.236.0.tar.gz \
  -o agent.tar.gz && tar -xzf agent.tar.gz

# 3. Configure — links this agent to Azure DevOps
./config.sh \
  --url https://dev.azure.com/{your-org} \
  --auth pat \
  --token {your-PAT} \
  --pool production-agents \
  --agent agent-vm-001 \
  --unattended

# 4. Install as a system service (starts on reboot automatically)
sudo ./svc.sh install
sudo ./svc.sh start
```

### On the VM (Windows):

```powershell
# 1. Create agent directory
mkdir C:\agent; cd C:\agent

# 2. Download agent
Invoke-WebRequest -Uri https://vstsagentpackage.azureedge.net/agent/3.236.0/vsts-agent-win-x64-3.236.0.zip `
  -OutFile agent.zip
Expand-Archive agent.zip -DestinationPath .

# 3. Configure
.\config.cmd --url https://dev.azure.com/{your-org} `
  --auth pat --token {your-PAT} `
  --pool production-agents --agent agent-vm-001 --unattended

# 4. Install as Windows Service
.\svc.cmd install
.\svc.cmd start
```

---

## YAML Configuration

```yaml
pool:
  name: production-agents   # self-hosted pool name registered in Azure DevOps
```

No `vmImage` — you control the VM image and what is installed on it.

---

## Why Regulated Industries Require This

### The Core Requirement

Regulations like **HIPAA**, **PCI-DSS**, **FedRAMP**, and **SOC 2** may require:
- Source code never leaves the organization's network
- Build artifacts are not transmitted to third-party infrastructure
- Access to internal databases, certificate authorities, or APIs during builds
- Full audit trail of who ran what on which machine

Microsoft-hosted agents fail all four requirements — code goes to Microsoft's infrastructure. VMSS and AKS can satisfy most requirements if deployed in a private VNet. But some regulations require **physical or on-premises** control.

### What "Private Network Access" Means in Practice

```
Pipeline needs to:
  → Run integration tests against internal database (10.0.0.5)
  → Pull packages from internal Artifactory (artifacts.internal.corp)
  → Sign binaries with internal HSM (hardware security module)
  → Access on-premises Active Directory for service accounts

Microsoft-hosted agent:  ❌ Cannot reach any of these (public internet only)
VMSS in private VNet:    ✅ Can reach Azure resources in same VNet
                         ❌ Cannot reach on-premises without VPN/ExpressRoute
Permanent self-hosted:   ✅ Can reach everything — same network as on-prem
```

---

## Cost Model

```
Fixed cost: VM running 24/7
  Example: Standard_D2s_v3 in East US
  → ~$70-100 USD/month per VM

No per-job cost. No scaling cost. Predictable monthly bill.

For 5 parallel agents:
  → 5 VMs × $80/month = $400/month (fixed)
  vs Microsoft-hosted: 5 slots × $40/month = $200/month
```

Permanent self-hosted is **more expensive at low scale** but justified when:
- Compliance mandates it regardless of cost
- Custom tooling worth the VM cost
- 24/7 availability with zero spin-up delay required

---

## Agent Service Behavior

| Event | Behavior |
|-------|---------|
| VM reboots | Agent service starts automatically (installed as system service) |
| Job queued | Agent picks up within seconds — no spin-up |
| Job completes | Agent immediately available for next job |
| Agent offline | Azure DevOps marks it offline — job waits for another agent |
| Multiple jobs | Each VM handles one job at a time (default) |

---

## Comparison with Other Options

| | Microsoft-Hosted | VMSS | AKS + KEDA | Permanent Self-Hosted |
|-|-----------------|------|------------|----------------------|
| Spin-up time | ~2 min | ~2-4 min | ~15-30 sec | **0 sec — always ready** |
| Idle cost | $40/slot/month | $0 (min=0) | $0 (min=0) | VM cost 24/7 |
| Private network | No | Partial (VNet) | Partial (VNet) | **Full — any network** |
| Custom tools | No (install per run) | Yes (VM image) | Yes (Docker image) | **Yes — installed permanently** |
| On-premises access | No | No (without VPN) | No (without VPN) | **Yes** |
| Compliance (HIPAA etc.) | No | Partial | Partial | **Yes** |
| Setup effort | Zero | Medium | High | Medium |

---

## Maintaining the Agent VM

Unlike cloud-managed options, you are responsible for:

| Task | Frequency |
|------|----------|
| OS security patches | Monthly |
| Azure DevOps agent updates | When new version released |
| Tool upgrades (Terraform, Azure CLI, etc.) | As needed |
| Disk space monitoring | Ongoing |
| Agent health monitoring | Ongoing |

In enterprises this is automated via:
- Azure Update Manager (OS patches)
- Configuration management tools (Ansible, Chef, Puppet) for tool versions
- Azure Monitor alerts for agent offline status

---

## When to Choose This Option

```
✅ Regulated industry — HIPAA, PCI-DSS, FedRAMP, SOC 2
✅ Pipeline must access on-premises resources (databases, APIs, HSMs)
✅ Zero spin-up delay required (SLA on pipeline start time)
✅ Custom tools that are complex to install per job
✅ Small team — simpler than VMSS/AKS operationally
```

---

## When NOT to Choose This Option

```
❌ Cost-sensitive — paying for VMs 24/7 even when no pipelines run
❌ High burst parallelism needed (VMSS auto-scales better)
❌ No compliance requirement — adds operational overhead for no benefit
❌ Team prefers zero infrastructure management (use Option 1)
```

---

## How This Applies to Our Project

Our `VIDHYA` agent (Option 5 — developer machine) is a simplified version of this pattern:
- Same agent software installed
- Same registration process
- Same `pool: name: MCP_VISH` YAML configuration
- **Difference:** A developer machine is not dedicated, not 24/7, not production-grade

In a real regulated deployment of MCPDevOps:
- A dedicated Azure VM would be provisioned in a private VNet
- Agent software installed and configured as a system service
- VM never deallocated — always ready for pipeline jobs
- Access to internal resources through VNet peering or private endpoints

---

## Related Topics

- `topic_agent_pools_real_world.md` — Overview comparison of all 5 options
- `topic_agent_option3_aks_keda.md` — AKS + KEDA containerized agents
- `topic_agent_option5_developer_machine.md` — Developer machine agent (what we use now)
