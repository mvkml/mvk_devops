# Topic: Pipeline Artifact Pattern — Persisting Terraform State Across Runs
**Category:** Azure DevOps Pipelines / Terraform  
**Encountered in:** MCPBootstrap pipeline design (azure-pipelines-bootstrap.yml)

---

## The Problem

Azure DevOps pipeline agents are **ephemeral** — every pipeline run starts with a fresh virtual machine. When the pipeline finishes, the VM is destroyed along with everything on it.

For MCPBootstrap (which uses local Terraform state), this means:
- Run 1: `terraform apply` creates storage account → `terraform.tfstate` written to agent disk
- Agent VM is destroyed
- Run 2: Agent has no `terraform.tfstate` → Terraform thinks nothing exists → tries to create storage account again → **fails (already exists)**

---

## The Solution: Publish + Download Artifact

Azure DevOps **Pipeline Artifacts** are files stored in Azure DevOps storage — not on the agent VM. They persist between pipeline runs.

**Pattern:**

```
Run 1:
  terraform apply
  → terraform.tfstate written to agent disk
  → PublishPipelineArtifact: upload terraform.tfstate to Azure DevOps

Run 2:
  DownloadPipelineArtifact: download terraform.tfstate from Azure DevOps → agent disk
  terraform apply (reads existing state → knows storage already exists → no-op)
  → PublishPipelineArtifact: upload updated terraform.tfstate
```

---

## How It Looks in the Pipeline YAML

```yaml
# Download previous state (continueOnError: true for first run — artifact doesn't exist yet)
- task: DownloadPipelineArtifact@2
  continueOnError: true
  inputs:
    artifactName: bootstrap-tfstate
    targetPath: $(System.DefaultWorkingDirectory)/terraform

# Run terraform
- script: terraform apply -auto-approve

# Save state for next run
- task: PublishPipelineArtifact@1
  inputs:
    targetPath: $(System.DefaultWorkingDirectory)/terraform/terraform.tfstate
    artifactName: bootstrap-tfstate
```

**`continueOnError: true`** on the download step is critical:
- Run 1: No artifact exists yet → download fails → `continueOnError` keeps the pipeline going
- Run 2+: Artifact exists → download succeeds → Terraform reads previous state

---

## Why Not Just Use Remote State for MCPBootstrap?

MCPBootstrap **creates** the remote state storage. It cannot use something that doesn't exist yet. This is the bootstrap problem — the artifact pattern is the workaround.

See: `topic_bootstrap_problem.md`

---

## Artifact vs Cache

| Pipeline Artifact | Pipeline Cache |
|------------------|---------------|
| Persistent — stored until manually deleted | Expires after 7 days of no activity |
| For outputs you want to keep long-term | For build dependencies (node_modules, etc.) |
| Downloaded explicitly by name | Restored by cache key match |
| **Use this for terraform.tfstate** | Not suitable for state files |

---

## Comparison: MCPBootstrap vs MCPDevOps State Storage

| | MCPBootstrap | MCPDevOps |
|-|-------------|-----------|
| State type | Local (no backend block) | Remote (azurerm backend) |
| State persistence | Pipeline Artifact | Azure Blob Storage |
| State location | Azure DevOps artifact store | `samcpterraformstate` / `tfstate` container |
| State locking | None (single pipeline) | Azure Blob lease locking |
