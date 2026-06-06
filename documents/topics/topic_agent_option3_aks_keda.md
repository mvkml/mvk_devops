# Topic: Agent Pool — Option 3: AKS Kubernetes Agents (KEDA)
**Category:** Azure DevOps Agent Pools  
**Series:** Agent Pool Options (3 of 5)  
**Related Overview:** `topic_agent_pools_real_world.md`

---

## What Is AKS + KEDA Agent Pool?

**AKS (Azure Kubernetes Service)** is Microsoft's managed Kubernetes cluster service.  
**KEDA (Kubernetes Event Driven Autoscaler)** is an open-source component that scales Kubernetes workloads based on external event sources — including Azure DevOps pipeline job queues.

Together, they enable **containerized Azure DevOps agents** that:
- Spin up as Kubernetes pods when pipeline jobs are queued
- Run the job inside the container
- Destroy the pod when the job finishes
- Scale to exactly the number of queued jobs — nothing more

---

## How It Works — Step by Step

```
Code pushed → pipeline triggered → job queued in Azure DevOps
  │
  ▼
KEDA polls Azure DevOps queue every ~30 seconds
  → Detects: 3 jobs pending, 0 agent pods running
  → Signals Kubernetes: "scale agent deployment to 3"
  │
  ▼
Kubernetes scheduler creates 3 agent pods
  → Each pod pulls the agent container image
  → Agent starts inside container
  → Registers with Azure DevOps
  → Picks up one queued job
  │
  ▼
Job runs inside the container
  │
  ▼
Job completes
  → Agent deregisters from Azure DevOps
  → Pod terminates automatically
  → KEDA sees queue empty → scales deployment to 0
  → No pods running → $0 compute cost
```

---

## Architecture Diagram

```
Azure DevOps (cloud)
  │   job queue: [Job A, Job B, Job C]
  │
  ▼
KEDA (inside AKS cluster)
  │   polls queue → detects 3 pending jobs
  │
  ▼
Kubernetes Deployment: azure-devops-agent
  ├── Pod-1  [agent container → running Job A]
  ├── Pod-2  [agent container → running Job B]
  └── Pod-3  [agent container → running Job C]

  Jobs complete → Pods terminated → Deployment scaled to 0
```

---

## Key Components

| Component | Role |
|-----------|------|
| AKS Cluster | Managed Kubernetes — hosts the agent pods |
| Agent Container Image | Docker image with Azure DevOps agent + your tools |
| KEDA | Watches Azure DevOps job queue → triggers pod scaling |
| ScaledObject | Kubernetes resource that tells KEDA what to watch and how to scale |
| Azure DevOps Agent Pool | Registered as self-hosted pool — pods register dynamically |

---

## Agent Container Image

You build a Docker image that includes the Azure DevOps agent software plus any tools your pipeline needs:

```dockerfile
FROM ubuntu:22.04

# Install Azure DevOps agent
RUN curl -fsSL https://aka.ms/AAfdvco -o /tmp/agent.tar.gz \
    && mkdir /agent && tar -xzf /tmp/agent.tar.gz -C /agent

# Install your tools
RUN apt-get install -y curl unzip \
    && curl -fsSL https://releases.hashicorp.com/terraform/1.7.0/terraform_1.7.0_linux_amd64.zip -o tf.zip \
    && unzip tf.zip -d /usr/local/bin/

# Install Azure CLI
RUN curl -sL https://aka.ms/InstallAzureCLIDeb | bash

WORKDIR /agent
ENTRYPOINT ["./start.sh"]
```

This image is stored in **Azure Container Registry (ACR)** and pulled by Kubernetes when a pod starts.

---

## KEDA ScaledObject Configuration

```yaml
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: azure-devops-agent-scaler
  namespace: azdo-agents
spec:
  scaleTargetRef:
    name: azure-devops-agent        # Kubernetes Deployment to scale
  minReplicaCount: 0                # scale to zero when idle
  maxReplicaCount: 20               # maximum pods (parallel jobs)
  triggers:
    - type: azure-pipelines
      metadata:
        poolID: "11"                # Azure DevOps agent pool ID
        organizationURLFromEnv: "AZP_URL"
      authenticationRef:
        name: pipeline-trigger-auth # PAT stored as Kubernetes Secret
```

When KEDA detects `N` pending jobs in pool `11`, it scales the Deployment to `N` replicas (pods).

---

## AKS vs VMSS Comparison

| | VMSS Agent Pool | AKS + KEDA |
|-|-----------------|------------|
| Unit of compute | Virtual Machine | Container (Pod) |
| Spin-up time | ~2-4 minutes (VM boot) | ~15-30 seconds (container pull) |
| Cost when idle | $0 (min=0) | $0 (min=0) |
| Image update | Rebuild VM image (Packer) | Rebuild Docker image (faster) |
| Isolation per job | Full VM isolation | Container isolation |
| Resource efficiency | One job per VM | Multiple pods per node |
| Setup complexity | Medium | High |
| Prerequisite | Azure VMSS | AKS cluster + KEDA installed |

**Key difference:** AKS agents spin up in ~15-30 seconds (container) vs ~2-4 minutes (VM). For teams running many short jobs, this saves significant wait time.

---

## Cost Model

```
AKS Node Pool (underlying VMs):
  → You define node count and size (e.g., 3x Standard_D4s_v3)
  → Nodes run 24/7 (or use cluster autoscaler to scale nodes too)

Agent Pods:
  → Scale 0 → N on demand (KEDA)
  → Multiple pods can run on one node (efficient bin-packing)
  → No extra cost per pod — you pay for the nodes only
```

With **cluster autoscaler** + **KEDA** together:
- 0 pipeline jobs → 0 agent pods → cluster autoscaler scales nodes to minimum
- Burst of 20 jobs → 20 pods → cluster autoscaler adds nodes → jobs run
- Burst ends → pods terminate → nodes scale back down

---

## YAML Configuration

```yaml
pool:
  name: aks-agent-pool   # name of the self-hosted pool registered in Azure DevOps
```

No `vmImage` — the container image is defined in the Kubernetes Deployment, not in the YAML.

---

## Setup Steps (High Level)

```
1. Create AKS cluster (Terraform)
2. Install KEDA on the cluster (Helm chart)
3. Build agent Docker image → push to ACR
4. Create Kubernetes Deployment (agent pods use this image)
5. Create KEDA ScaledObject (watches Azure DevOps queue)
6. Register pool in Azure DevOps (self-hosted pool)
7. Update pipeline YAML to use pool name
```

---

## Advantages

| Advantage | Detail |
|-----------|--------|
| Fastest spin-up | ~15-30 seconds vs ~2-4 minutes for VMs |
| Scale to zero | No pods running when idle → $0 agent cost |
| Efficient resource use | Multiple pods per node — better bin-packing than 1 job per VM |
| Consistent environments | Container image is version-controlled — exact same tools every run |
| Fast image updates | Rebuild Docker image in minutes vs VM image in 20-30 min |
| Native Kubernetes integration | Works with existing cluster RBAC, networking, secrets |

---

## Limitations

| Limitation | Detail |
|-----------|--------|
| Requires AKS cluster | Adds infrastructure cost and management overhead |
| High setup complexity | KEDA, ScaledObject, ACR, Deployment — multiple moving parts |
| Container isolation only | Not full VM isolation — shared kernel (security consideration) |
| Docker-in-Docker complexity | Running Docker builds inside containers requires privileged mode or workarounds |
| AKS node cost | Even at 0 pods, AKS nodes may still run (unless cluster autoscaler is also configured) |

---

## When to Choose This Option

```
✅ Team already operating an AKS cluster
✅ Want fastest possible agent spin-up time
✅ Running many short pipeline jobs (< 5 min each)
✅ Want container-level consistency and reproducibility
✅ Already using Docker images as build environments
```

---

## When NOT to Choose This Option

```
❌ No existing Kubernetes infrastructure (setup cost too high)
❌ Pipeline jobs require full VM isolation (regulated workloads)
❌ Jobs need to run Docker builds with complex daemon requirements
❌ Team unfamiliar with Kubernetes — operational overhead is high
❌ Simple project — VMSS or paid Microsoft-hosted is simpler
```

---

## How This Applies to Our Project

Our MCPDevOps project does not use Kubernetes today. Adding AKS for agent pools would introduce significant infrastructure complexity for a Terraform pipeline that runs infrequently.

**Real-world scenario where this fits our project architecture:**
- The project already provisions AKS as application infrastructure (e.g., `rg-mcp-dev` contains an AKS cluster)
- The same cluster is reused for CI/CD agent pods
- Result: pipeline agents run inside the same infrastructure they are deploying to

---

## Key Terms

| Term | Meaning |
|------|---------|
| AKS | Azure Kubernetes Service — managed Kubernetes |
| KEDA | Kubernetes Event Driven Autoscaler — scales pods based on external queue depth |
| ScaledObject | KEDA custom resource — defines what to watch and how to scale |
| Pod | Smallest Kubernetes unit — one container (or group) running on a node |
| Deployment | Kubernetes resource managing a set of identical pods |
| ACR | Azure Container Registry — stores your Docker images |
| Cluster Autoscaler | Kubernetes component that adds/removes nodes based on pod demand |

---

## Related Topics

- `topic_agent_pools_real_world.md` — Overview comparison of all 5 options
- `topic_agent_option2_vmss.md` — Azure VMSS agent pool (VM-based scaling)
- `topic_agent_option4_selfhosted_permanent.md` — Permanent self-hosted agents on dedicated VMs
