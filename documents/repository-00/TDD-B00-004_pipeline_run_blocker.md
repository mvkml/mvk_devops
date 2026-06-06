# TDD-B00-004 — MCPBootstrap Pipeline Run: Errors and Blocker
**Version:** 20260604_120000_pipeline_run_blocker  
**Repository:** MCPBootstrap (Repository 0)  
**Type:** Incident Record / Troubleshooting Log  
**Step:** B0-8 — Run MCPBootstrap-CI Pipeline

---

## What We Tried

Triggered `MCPBootstrap-CI` (Pipeline ID: 5) via REST API:

```
POST https://dev.azure.com/mvishnukiran05/{projectId}/_apis/build/builds?api-version=7.0
Body: { "definition": { "id": 5 }, "sourceBranch": "refs/heads/main" }
```

Two build runs were triggered. Both failed — different reasons.

---

## Error 1 — Build ID 7: Pool Not Authorized (Immediate Failure)

**Error message:**
```
The pipeline is not valid.
Could not find a pool with name Azure Pipelines.
The pool does not exist or has not been authorized for use.
```

**Root cause:**

The YAML file `azure-pipelines-bootstrap.yml` specifies:
```yaml
pool:
  vmImage: ubuntu-latest
```

`ubuntu-latest` requires the **"Azure Pipelines"** Microsoft-hosted pool. That pool existed at the organization level (Pool ID: 9) but had **no project-scoped queue entry** — so Azure DevOps rejected the pipeline as invalid before it could even queue.

**Fix applied:**

Created a project-scoped queue linking org pool ID 9 to the `MCPBootstrap` project:

```
POST https://dev.azure.com/mvishnukiran05/{projectId}/_apis/distributedtask/queues?api-version=7.0
Body: { "name": "Azure Pipelines", "pool": { "id": 9 }, "allPipelines": { "authorized": true } }
```

Result: Queue ID 13 (`Azure Pipelines`) created and authorized for all pipelines in the project.

---

## Error 2 — Build ID 8: notStarted Indefinitely (No Agent Available)

**Observation:**

Build queued successfully. Status polled every 20 seconds for 11 minutes:

```
Status: notStarted | Result: (empty)
Status: notStarted | Result: (empty)
... (repeated for ~11 minutes)
Status: completed  | Result: canceled
```

Build was manually cancelled after 11 minutes. It never transitioned from `notStarted` to `inProgress`.

**Root cause:**

Microsoft changed the policy for new Azure DevOps organizations. **Free parallel jobs are not granted automatically.** Without approved parallel job minutes, the Microsoft-hosted "Azure Pipelines" pool accepts the queue request but never assigns an agent — the build waits forever.

**What "notStarted" means in this context:**

```
Build queued → assigned to "Azure Pipelines" pool
             → pool waiting to allocate a hosted agent VM
             → no VM available (0 parallel jobs approved)
             → stays in notStarted indefinitely
```

---

## Agent Inventory — What We Have

| Agent | Pool | Pool ID | Project Queue ID | Status |
|-------|------|---------|------------------|--------|
| Microsoft-hosted (ubuntu-latest) | Azure Pipelines | 9 | 13 | No parallel jobs approved — cannot run |
| `VIDHYA` (self-hosted) | `MCP_VISH` | 10 | 11 | Registered — **offline** |

---

## Current Blocker

Step B0-8 cannot complete. No agent is available to execute the pipeline.

---

## Two Options to Resolve

### Option A — Start the Self-Hosted Agent `VIDHYA` (Fast)

1. Find where the Azure DevOps agent is installed on the machine running `VIDHYA`
2. Navigate to the agent folder and run:
   ```
   .\run.cmd
   ```
3. Update `azure-pipelines-bootstrap.yml` in the MCPBootstrap repository:
   ```yaml
   # Change FROM:
   pool:
     vmImage: ubuntu-latest

   # Change TO:
   pool:
     name: MCP_VISH
   ```
4. Same change needed in `azure-pipelines.yml` in the MCPDevOps repository
5. Re-trigger the pipeline — it will pick up the now-online `VIDHYA` agent

**Timeline:** Immediate — once agent is running, pipeline can be triggered right away.

---

### Option B — Request Free Microsoft-Hosted Parallel Jobs (Slow)

1. Submit request at: `https://aka.ms/azpipelines-parallelism-request`
2. Fill in org name: `mvishnukiran05` and explain the use case
3. Microsoft reviews and approves (typically 2-3 business days)
4. Once approved, the existing YAML (`vmImage: ubuntu-latest`) works without changes

**Timeline:** 2-3 business days minimum.

---

## Decision

**Option A is recommended** — it unblocks Step B0-8 immediately without waiting for Microsoft approval. The `VIDHYA` agent is already registered in the `MCP_VISH` pool; it just needs to be started on the host machine.

---

## What Happens After the Blocker Is Resolved

Once the pipeline successfully runs, it will create:

| Resource | Name | Azure Region |
|----------|------|-------------|
| Resource Group | `rg-terraform-state` | Central India |
| Storage Account | `samcpterraformstate` | Central India |
| Blob Container | `tfstate` | (inside storage account) |

These are the prerequisites for Step 11 — MCPDevOps `terraform init` connects to `samcpterraformstate` for remote state.

---

## Related Documents

- `TDD-B00-002_mcpbootstrap_build_pipeline.md` — how the build pipeline was created
- `TDD-B00-003_why_no_release_pipeline.md` — why MCPBootstrap has no Release Pipeline
- `CHECKLIST-B00-002_20260604_004852_build_pipeline_done.md` — state before this step
