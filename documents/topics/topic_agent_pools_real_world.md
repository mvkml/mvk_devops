# Topic: Agent Pools — Real-World Enterprise Scenarios
**Category:** Azure DevOps Infrastructure  
**Encountered in:** Step B0-8 — MCPBootstrap pipeline blocked due to no available agent

---

## The Problem with Learning-Environment Options

| Our Option | Why It's Not Real-World |
|-----------|------------------------|
| Start self-hosted agent manually (VIDHYA on dev machine) | Developer's laptop goes offline — pipelines randomly fail when machine sleeps, reboots, or developer is on leave |
| Request free Microsoft parallel jobs | Free-tier workaround for open-source/personal projects only — enterprises never wait 2-3 days for Microsoft approval |

---

## Real-World Enterprise Options

### Option 1 — Purchase Microsoft-Hosted Parallel Jobs (Most Common)

Enterprises pay for parallel job slots directly in Azure DevOps.

```
Azure DevOps → Organization Settings → Billing
→ Buy parallel jobs for Microsoft-hosted agents
→ Cost: ~$40 USD / month per parallel job slot
```

**How it works:**
- Each parallel job slot = 1 pipeline job running at a time
- Microsoft provisions clean Ubuntu/Windows/macOS VMs per run
- No infrastructure to manage — Microsoft handles everything
- Scale by buying more slots

**Used by:** Most small-to-medium teams, SaaS companies  
**YAML:** Unchanged — `pool: vmImage: ubuntu-latest` works immediately after purchase

---

### Option 2 — Azure VMSS Agent Pool (Enterprise Gold Standard)

Azure DevOps integrates natively with **Azure Virtual Machine Scale Sets (VMSS)**. Azure DevOps signals the scale set to provision VMs on demand and deallocate them when idle.

```
Pipeline job queued
  → Azure DevOps signals VMSS: "I need an agent"
  → VMSS provisions a new VM (typically 2-3 minutes)
  → Agent installs, registers, picks up the job
  → Job completes
  → VM deallocated automatically (cost stops)
```

**Why enterprises choose this:**
- Pay only for compute time (cheaper than per-job pricing at scale)
- Agents can have custom software pre-baked into the VM image
- Works inside a private VNet — code stays on network
- Azure DevOps handles scaling logic — no manual intervention

**YAML change required:**
```yaml
pool:
  name: <your-vmss-pool-name>   # instead of vmImage: ubuntu-latest
```

**Used by:** Large enterprises, teams with custom tooling, private network requirements

---

### Option 3 — AKS Kubernetes Agent Pool (Cloud-Native)

Teams already running Kubernetes use containerized agents that spin up as pods on demand, driven by **KEDA** (Kubernetes Event Driven Autoscaler).

```
Pipeline queued
  → KEDA detects pending Azure DevOps jobs
  → Spins up agent pod in AKS cluster
  → Job runs inside container
  → Pod destroyed on completion
```

**Advantages over VMSS:**
- Sub-minute spin-up time (container vs full VM)
- Zero cost when idle (no pods running)
- Integrates with existing Kubernetes infrastructure

**Used by:** Cloud-native shops already operating AKS clusters

---

### Option 4 — Permanent Self-Hosted Agents on Dedicated VMs (Regulated Industries)

For environments where **code cannot leave the network** — regulated industries (banking, healthcare, government). Dedicated VMs run the agent service 24/7 inside a private network.

```
On-premises or private Azure VNet
  → 1–N VMs running Azure DevOps agent service continuously
  → Pipelines always have an agent ready (no spin-up delay)
  → Code, secrets, and artifacts never touch the public internet
```

**Why this is required:**
- HIPAA, PCI-DSS, FedRAMP, SOC 2 compliance mandates
- Source code and build artifacts must remain within the organization's network
- Sometimes required to access internal resources (databases, package registries, internal APIs)

**Cost tradeoff:** VMs run 24/7 → higher fixed cost, but compliance is non-negotiable  
**Used by:** Financial institutions, healthcare providers, government agencies

---

## Decision Guide

| Scenario | Recommended Approach |
|---------|---------------------|
| Small team, standard cloud project | Purchase Microsoft-hosted parallel jobs |
| Medium/large team, custom tooling, private network | Azure VMSS agent pool |
| Cloud-native team, already on AKS | Kubernetes agent pool (KEDA) |
| Regulated industry — code must stay on-prem / private VNet | Permanent self-hosted agents on dedicated VMs |
| Learning / personal project | Start self-hosted agent manually (dev machine) |

---

## How This Applies to Our Project

Our current setup:
- `VIDHYA` agent on a developer's machine = learning environment only
- Real deployment of this same pipeline → use **Azure VMSS agent pool**
- One Terraform resource creates the scale set; Azure DevOps manages auto-scaling automatically
- Pool would be provisioned as part of the infrastructure setup (before pipelines run)

---

## Key Terms

| Term | Meaning |
|------|---------|
| Parallel job | One pipeline job running at a time — you buy slots |
| Agent pool | Organization-level grouping of agents (global) |
| Agent queue | Project-scoped reference to an agent pool |
| VMSS | Virtual Machine Scale Set — Azure's auto-scaling VM infrastructure |
| KEDA | Kubernetes Event Driven Autoscaler — scales pods based on event queue depth |
| Self-hosted agent | Any machine you manage that runs the Azure DevOps agent service |
| Microsoft-hosted agent | Ephemeral VM managed by Microsoft, provisioned per job |
