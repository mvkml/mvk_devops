# Topic: Agent Pool — Option 2: Azure VMSS Agent Pool (Auto-Scaling)
**Category:** Azure DevOps Agent Pools  
**Series:** Agent Pool Options (2 of 5)  
**Related Overview:** `topic_agent_pools_real_world.md`

---

## What Is a VMSS Agent Pool?

**Azure Virtual Machine Scale Set (VMSS)** is an Azure service that manages a group of identical VMs and automatically scales the count up or down based on demand.

When integrated with Azure DevOps:
- Azure DevOps monitors the pipeline job queue
- When jobs are queued, it signals the VMSS to add VMs
- Each new VM registers itself as an agent and picks up a job
- When jobs finish and the queue is empty, VMs are deallocated

You own the VMs (and the VM image), but Azure DevOps manages the scaling logic automatically.

---

## How It Works — Step by Step

```
Code pushed → pipeline triggered
  → Azure DevOps detects job in queue
  → No agent available → signals VMSS: "scale up by 1"
  → VMSS provisions a new VM from your custom image
  → VM boots → agent software starts → registers with Azure DevOps
  → Agent picks up the queued job
  → Job runs
  → Job completes
  → Azure DevOps signals VMSS: "this agent is idle"
  → VMSS deallocates the VM (billing stops)
```

Scale-up and scale-down happen automatically — no human intervention needed.

---

## Architecture Diagram

```
Azure DevOps (cloud)
  │
  │  "Need 3 agents"
  ▼
Azure VMSS (your Azure subscription)
  ├── VM-001  [agent: running job A]
  ├── VM-002  [agent: running job B]
  └── VM-003  [agent: running job C]

  Queue empty → VMs deallocated → cost stops

  New job arrives → VM-001 provisioned again → picks up job
```

---

## VMSS Agent Pool vs Microsoft-Hosted

| | Microsoft-Hosted | VMSS Agent Pool |
|-|-----------------|-----------------|
| Who owns the VMs | Microsoft | You (in your Azure subscription) |
| VM image | Microsoft standard images | Your custom image (or standard) |
| Scaling | Microsoft manages | Azure DevOps + VMSS manages |
| Private network access | No | Yes — runs in your VNet |
| Custom pre-installed tools | No (must install each run) | Yes — baked into VM image |
| Cost model | Per parallel job slot (~$40/month) | Per VM compute time (pay per use) |
| Cost at scale (50+ jobs) | Expensive | Much cheaper |
| Setup complexity | Zero | Medium (Terraform + VM image) |

---

## VM Image Options

You can use:

### Standard Azure Marketplace Image
Use Microsoft's pre-built Azure Pipelines agent images directly:
```
Publisher: MicrosoftVisualStudio
Offer:     visualstudio2022
SKU:       vs-2022-ent-latest-ws2022
```

### Custom Image (Packer)
Build your own VM image with exactly the tools you need pre-installed:
```
HashiCorp Packer → builds custom VM image
  → Installs: Terraform, Azure CLI, Docker, your internal tools
  → Stores image in Azure Compute Gallery
  → VMSS uses this image for all agent VMs
```

Custom images eliminate the cost of installing tools on every pipeline run (which can add 3-5 min per job).

---

## Configuration in Azure DevOps

### Step 1 — Create the VMSS in Azure (Terraform example)

```hcl
resource "azurerm_linux_virtual_machine_scale_set" "agent_pool" {
  name                = "vmss-azdo-agents"
  resource_group_name = azurerm_resource_group.agents.name
  location            = "centralindia"
  sku                 = "Standard_D2s_v3"
  instances           = 0   # start at 0 — Azure DevOps manages count

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  # ... network, OS disk, identity config
}
```

### Step 2 — Register VMSS as Agent Pool in Azure DevOps

```
Azure DevOps → Organization Settings → Agent Pools → Add Pool
→ Pool type: Azure Virtual Machine Scale Set
→ Azure subscription: (select your subscription)
→ Virtual machine scale set: vmss-azdo-agents
→ Set minimum agents: 0    (deallocate when idle → save cost)
→ Set maximum agents: 10   (cap to control spend)
→ Set idle time before scale-down: 30 minutes
```

### Step 3 — YAML Change

```yaml
# Change FROM (Microsoft-hosted):
pool:
  vmImage: ubuntu-latest

# Change TO (VMSS):
pool:
  name: vmss-azdo-agents   # matches the pool name you registered
```

---

## Scaling Settings

| Setting | Meaning | Recommended Value |
|---------|---------|------------------|
| Minimum agents | VMs always running (even when idle) | `0` (save cost) or `1` (faster start) |
| Maximum agents | Cap on VMs to control cost | `5–20` depending on team size |
| Idle time before scale-down | How long an idle VM waits before deallocation | `30 min` (balance cost vs spin-up wait) |

Setting minimum to `0` means:
- When no jobs are queued → 0 VMs running → $0 compute cost
- First job queued → VM spins up (~2-4 min) → job starts
- Last job finishes → VM idles for 30 min → VM deallocated

Setting minimum to `1` means:
- Always 1 VM running (warm agent) → first job starts immediately (no spin-up wait)
- Cost: 1 VM running 24/7 regardless of whether pipelines run

---

## Cost Comparison — Microsoft-Hosted vs VMSS

Scenario: 1 team, 100 pipeline runs/month, avg 10 min per run

| | Microsoft-Hosted | VMSS (Standard_D2s_v3) |
|-|-----------------|------------------------|
| Monthly cost | $40 (1 slot) | ~$8 (compute time only) |
| 10 parallel jobs | $400/month | ~$25–$50/month |
| Idle cost | $40/month regardless | $0 (min=0 setting) |

VMSS becomes significantly cheaper at scale (10+ parallel jobs).

---

## Advantages

| Advantage | Detail |
|-----------|--------|
| Auto-scales to zero | No cost when no pipelines are running |
| Private network access | Runs inside your Azure VNet — can reach databases, internal APIs |
| Custom VM images | Pre-install tools once in image — no installation per job |
| Cost-efficient at scale | Pay only for compute time, not per parallel slot |
| Full control | You choose VM size, OS, region, network |

---

## Limitations

| Limitation | Detail |
|-----------|--------|
| Setup required | Must create VMSS in Azure + register in Azure DevOps |
| VM spin-up delay | ~2-4 min per job if min=0 (same as Microsoft-hosted) |
| Image maintenance | Must update VM image when tools need upgrading |
| Azure subscription required | Must have Azure subscription with VMSS resource |

---

## When to Choose This Option

```
✅ Medium to large team (10+ pipeline runs/day)
✅ Need access to private Azure VNet or on-premises resources via VPN
✅ Want custom pre-installed tools (no install step per job)
✅ Cost optimization is important
✅ Already using Azure infrastructure
```

---

## When NOT to Choose This Option

```
❌ Simple project with infrequent pipelines (Option 1 is simpler)
❌ Need macOS agents (VMSS is Linux/Windows only)
❌ Strict compliance requiring air-gapped / on-premises agents (use Option 4)
❌ Already on Kubernetes — AKS agents (Option 3) are better
```

---

## How This Applies to Our Project

In a real enterprise deployment of the MCPDevOps pipeline:
- Create a VMSS in Azure (alongside `rg-mcp-dev` provisioning)
- Register it as an Azure DevOps agent pool
- Update both YAML files to use `pool: name: <vmss-pool>`
- The VMSS auto-scales as pipeline load increases

The VMSS itself would be created by Terraform — managed as code in the same repository that manages the rest of the infrastructure.

---

## Related Topics

- `topic_agent_pools_real_world.md` — Overview comparison of all 5 options
- `topic_agent_option1_microsoft_hosted.md` — Microsoft-hosted agents
- `topic_agent_option3_aks_keda.md` — Kubernetes-based agents (AKS + KEDA)
