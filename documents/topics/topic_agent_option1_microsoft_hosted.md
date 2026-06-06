# Topic: Agent Pool — Option 1: Microsoft-Hosted Agents (Paid Parallel Jobs)
**Category:** Azure DevOps Agent Pools  
**Series:** Agent Pool Options (1 of 5)  
**Related Overview:** `topic_agent_pools_real_world.md`

---

## What Is a Microsoft-Hosted Agent?

A **Microsoft-hosted agent** is a clean, ephemeral virtual machine provisioned and managed entirely by Microsoft. Every time a pipeline job runs:

1. Microsoft spins up a **fresh VM** from a pre-built image
2. Your pipeline runs on it
3. The VM is **destroyed** when the job finishes — nothing persists

You do not own, manage, or connect to these VMs. Microsoft handles OS patching, agent software updates, and capacity.

---

## How Parallel Jobs Work

A **parallel job** is one pipeline job slot — one job running at a time.

```
1 parallel job purchased:
  Job A queued → runs immediately
  Job B queued → waits for Job A to finish → then runs

2 parallel jobs purchased:
  Job A queued → runs immediately (slot 1)
  Job B queued → runs immediately (slot 2)
  Job C queued → waits for A or B to finish
```

For most small teams with 1-2 pipelines running sequentially, **1 parallel job is enough**.

---

## Available VM Images

| YAML Value | OS | Pre-installed Tools |
|-----------|-----|-------------------|
| `ubuntu-latest` | Ubuntu 22.04 | Docker, Terraform, Azure CLI, Python, Node, Java |
| `windows-latest` | Windows Server 2022 | .NET, NuGet, MSBuild, Azure CLI |
| `macos-latest` | macOS 13 | Xcode, CocoaPods, Homebrew |

> `ubuntu-latest` is the most commonly used — it has the broadest tool coverage and fastest spin-up.

---

## Cost

| Type | Price (approximate) |
|------|-------------------|
| Microsoft-hosted parallel job | ~$40 USD / month per slot |
| Self-hosted parallel job (bring your own agent) | Free (first 1 slot), ~$15/month per additional slot |
| Free tier for public projects | Unlimited |
| Free tier for private projects | 0 — must purchase (new orgs after 2021) |

> Microsoft stopped providing free parallel jobs for private projects in new organizations in 2021. This is why our Build 8 got stuck in `notStarted` — we never purchased a slot.

---

## How to Purchase (Step by Step)

```
1. Go to: https://dev.azure.com/{your-org}
2. Organization Settings → Billing
3. Set up billing (link to Azure subscription)
4. Under "MS Hosted CI/CD" → increase parallel jobs to 1
5. Save → takes effect within minutes
```

No infrastructure changes. No YAML changes. Pipeline runs immediately after purchase.

---

## YAML Configuration

```yaml
pool:
  vmImage: ubuntu-latest   # Microsoft-hosted — clean Ubuntu VM per run
```

This is the default for most YAML pipelines. Once parallel jobs are purchased, this just works.

---

## What Happens Step by Step When a Job Runs

```
Pipeline triggered (code push / manual)
  → Azure DevOps looks for an available parallel job slot
  → Slot available → Microsoft provisions a fresh VM
      (Ubuntu 22.04, ~2 min spin-up)
  → Agent software installs and registers automatically
  → Your pipeline steps execute
  → Job completes
  → VM destroyed — no state preserved
  → Slot freed for next job
```

---

## Advantages

| Advantage | Detail |
|-----------|--------|
| Zero infrastructure management | Microsoft owns the VMs |
| Always up-to-date | OS patches, agent updates handled automatically |
| Clean environment every run | No leftover state from previous jobs |
| Multiple OS options | Ubuntu, Windows, macOS in same pipeline |
| No VPN or network config needed | Runs on Microsoft's network |

---

## Limitations

| Limitation | Detail |
|-----------|--------|
| Cannot access private resources | No access to on-prem databases, internal APIs, private VNets |
| Cost per slot | $40/month — adds up with many parallel teams |
| Spin-up time | ~2 min per job (VM provisioning) |
| No custom pre-installed tools (without workaround) | Must install tools in pipeline steps or use custom Docker image |
| Data leaves your network | Source code goes to Microsoft's infrastructure |

---

## When to Choose This Option

```
✅ Small to medium team
✅ Cloud-only infrastructure (no private network access needed)
✅ Standard tools (Docker, Terraform, Azure CLI, Python, Node)
✅ Don't want to manage any infrastructure
✅ Predictable pipeline costs acceptable
```

---

## When NOT to Choose This Option

```
❌ Need access to private VNet / on-premises resources
❌ Compliance requires code to stay on your network (HIPAA, PCI, FedRAMP)
❌ Need custom software not available on standard images
❌ Running 50+ parallel jobs where VMSS would be cheaper
```

---

## How This Applies to Our Project

Our `azure-pipelines-bootstrap.yml` and `azure-pipelines.yml` both use:
```yaml
pool:
  vmImage: ubuntu-latest
```

This is configured for Microsoft-hosted agents. The only reason it failed (Build 8 stuck in `notStarted`) was that we never purchased a parallel job slot.

**To fix with this option:** Purchase 1 Microsoft-hosted parallel job under Organization Settings → Billing. Pipeline runs immediately — no other changes needed.

**Why we are not doing this now:** We are using a self-hosted agent (Option 5 — developer machine) for our learning environment to avoid the monthly cost.

---

## Related Topics

- `topic_agent_pools_real_world.md` — Overview comparison of all 5 options
- `topic_agent_option2_vmss.md` — Azure VMSS auto-scaling agent pool
- `topic_pipeline_artifact_pattern.md` — Why ephemeral agents need artifact publishing
