# Technical Design Document — TDD-009
# Why and What — Azure Storage Account for Terraform Remote State
# Project  : MCPDevOps
# Version  : 20260603_180000_tdd_009_why_and_what_storage_account
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active — Pre-Execution Reference (Step 5 not yet run)

---

## Purpose

This document explains — before Step 5 is executed:
- Why a Storage Account is required for this project
- What Terraform state is and why it matters
- Why remote state is better than local state
- What exactly will be created in Azure
- How the creation will be done (PowerShell + az CLI)

---

## 1. The Direct Dependency — Why Step 5 Must Happen First

Our `main.tf` contains this block:

```hcl
backend "azurerm" {
  resource_group_name  = "rg-terraform-state"
  storage_account_name = "samcpterraformstate"
  container_name       = "tfstate"
  key                  = "terraform.tfstate"
}
```

When the Build Pipeline runs `terraform init`, Terraform reads this block and
immediately tries to connect to `samcpterraformstate` in Azure.

**If the storage account does not exist:**
```
Error: Failed to get existing workspaces: containers "tfstate" not found
```

The pipeline stops at Step 2 (terraform init). Nothing else runs.
No validate. No plan. No artifact. Pipeline = FAILED.

**If the storage account exists:**
```
Initializing the backend...
Successfully configured the backend "azurerm"!
```

Pipeline continues. All 5 steps run. Artifact is published.

This is why Step 5 must be completed before the Build Pipeline is created or triggered.

---

## 2. What is Terraform State?

Every time Terraform creates or modifies a resource in Azure, it writes a record
of what it did into a file called `terraform.tfstate`.

This file is Terraform's memory. It tracks:
- What resources exist
- What their current configuration is
- What Azure assigned to them (IDs, names, properties)

### Example — What the State File Looks Like After First Apply

```json
{
  "resources": [
    {
      "type": "azurerm_resource_group",
      "name": "mcp_rg",
      "instances": [
        {
          "attributes": {
            "id":       "/subscriptions/ce658dab-.../resourceGroups/rg-mcp-dev",
            "name":     "rg-mcp-dev",
            "location": "centralindia",
            "tags": {
              "Environment": "Dev",
              "Project":     "MasterControlProgram",
              "ManagedBy":   "Terraform",
              "CreatedBy":   "AzureDevOps"
            }
          }
        }
      ]
    }
  ]
}
```

---

## 3. Why State is Critical — The Without-vs-With Comparison

### Without State File

```
Run 1: terraform apply → Creates rg-mcp-dev ✓
Run 2: terraform apply → Tries to create rg-mcp-dev again
                       → Azure says: "Resource already exists"
                       → ERROR ✗
```

Terraform has no memory. It does not know what it already created.
Every run looks like a fresh start. Duplicates, errors, chaos.

### With State File

```
Run 1: terraform apply → Creates rg-mcp-dev → Writes state file ✓
Run 2: terraform plan  → Reads state file
                       → Sees rg-mcp-dev already exists
                       → Compares: desired = existing → No changes needed
                       → Plan: 0 to add, 0 to change, 0 to destroy ✓
```

Terraform knows what already exists. It only changes what needs to change.
This is called **idempotency** — running the same code multiple times gives
the same result without errors.

---

## 4. Why Remote State — Not Local

Terraform can store the state file locally (on the machine running it)
or remotely (in a cloud storage service).

### Local State — What Happens on a Pipeline Agent

```
Pipeline Run 1:
  Ubuntu VM spins up (clean)
  terraform apply → creates rg-mcp-dev
  Writes terraform.tfstate to /home/agent/work/terraform/
  Pipeline finishes
  VM is DESTROYED ← state file is GONE

Pipeline Run 2:
  New Ubuntu VM spins up (clean — no files from Run 1)
  terraform plan → no state file found
  Terraform assumes nothing exists
  Tries to create rg-mcp-dev again → Azure error (already exists)
  Pipeline FAILS
```

Local state does not survive pipeline runs. The agent VM is temporary.

### Remote State — Azure Blob Storage

```
Pipeline Run 1:
  Ubuntu VM spins up
  terraform init → connects to samcpterraformstate/tfstate/terraform.tfstate
  terraform apply → creates rg-mcp-dev
  Writes terraform.tfstate to Azure Blob Storage ← PERMANENT
  Pipeline finishes
  VM is destroyed — state file STAYS in Azure

Pipeline Run 2:
  New Ubuntu VM spins up
  terraform init → connects to samcpterraformstate/tfstate/terraform.tfstate
  Reads state file from Azure ← rg-mcp-dev is recorded
  terraform plan → 0 changes needed
  Pipeline SUCCESS
```

The state file outlives every pipeline run. Any agent, anywhere, any time,
connects to the same state.

---

## 5. Remote State Comparison Table

| Feature | Local State | Remote State (Azure Blob) |
|---------|------------|--------------------------|
| Survives pipeline run | No — VM destroyed | Yes — permanent in Azure |
| Shared between runs | No | Yes |
| Multiple agents | No — each has own copy | Yes — one shared copy |
| Accidental deletion risk | High | Low — Azure redundancy |
| Concurrent run safety | None | Azure blob leasing (lock) |
| Audit trail | None | Azure Blob versioning |

Remote state is the only viable option for CI/CD pipelines.

---

## 6. What Will Be Created in Azure — Step 5

Three Azure resources will be created, in this exact order:

```
Azure Subscription: ce658dab-cae6-43c7-aa43-3f8c2ea7f68f
│
└── Resource Group: rg-terraform-state          ← Container for the storage account
    └── Storage Account: samcpterraformstate    ← Blob storage service
        └── Container: tfstate                  ← Bucket inside the storage account
            └── terraform.tfstate               ← Written by Terraform later (not now)
```

### Resource Details

| Resource | Name | Value |
|----------|------|-------|
| Resource Group | `rg-terraform-state` | Location: Central India |
| Storage Account | `samcpterraformstate` | SKU: Standard_LRS, Kind: StorageV2 |
| Blob Container | `tfstate` | Access: Private (no public access) |

### Why Standard_LRS?

LRS = Locally Redundant Storage.
Azure keeps 3 copies of the state file within the same datacenter.
Sufficient for a state file — no need for geo-replication (GRS).
Cost-effective.

### Why Private Access on the Container?

The `tfstate` container is set to **Private**.
- No public internet access
- Only authenticated requests (Service Principal) can read/write the state
- Terraform authenticates via the Service Connection (`azure-sc-terraform`)

---

## 7. Important Clarification — What Is NOT Created in This Step

| Item | Created in Step 5? | When Created |
|------|-------------------|--------------|
| `rg-terraform-state` resource group | Yes | Step 5 |
| `samcpterraformstate` storage account | Yes | Step 5 |
| `tfstate` blob container | Yes | Step 5 |
| `terraform.tfstate` file | **No** | First time `terraform apply` runs (Step 12) |
| `rg-mcp-dev` resource group | **No** | When `terraform apply` runs (Step 12) |

The state file is created automatically by Terraform on first apply.
We only need to create the container that will hold it.

---

## 8. How Step 5 Will Be Executed

We use `az` CLI (Azure CLI) commands — not REST API.

### Why az CLI Instead of REST API Here?

| Method | Pros | Cons |
|--------|------|------|
| REST API | No extra tools | Requires 5+ separate calls, token management |
| az CLI | 3 simple commands | Requires az CLI installed |

`az` CLI is available on all standard Windows 11 machines.
It handles authentication, token refresh, and error messages automatically.

### Authentication — Service Principal Login

```powershell
az login --service-principal `
  --username <ARM_CLIENT_ID> `
  --password <ARM_CLIENT_SECRET> `
  --tenant   <ARM_TENANT_ID>
```

This authenticates as the Service Principal — the same identity that
will later be used by Terraform and the Azure DevOps pipeline.

### The 4 Commands

```powershell
# Step A: Login as Service Principal
az login --service-principal -u $clientId -p $clientSecret --tenant $tenantId

# Step B: Set the active subscription
az account set --subscription $subscriptionId

# Step C: Create Resource Group for state storage
az group create --name "rg-terraform-state" --location "centralindia"

# Step D: Create Storage Account
az storage account create `
  --name              "samcpterraformstate" `
  --resource-group    "rg-terraform-state" `
  --location          "centralindia" `
  --sku               Standard_LRS `
  --kind              StorageV2 `
  --min-tls-version   TLS1_2

# Step E: Create Blob Container
az storage container create `
  --name         "tfstate" `
  --account-name "samcpterraformstate" `
  --auth-mode    login
```

---

## 9. How This Connects to the Rest of the Pipeline

```
Step 5 creates:  samcpterraformstate / tfstate container
                          │
                          ▼
Step 6 creates:  Variable Group with ARM secrets
                          │
                          ▼
Step 7 creates:  Service Connection (azure-sc-terraform)
                          │
                          ▼
Step 8 creates:  Build Pipeline → reads azure-pipelines.yml
                          │
                          ▼
Build Pipeline runs:
  terraform init  → connects to samcpterraformstate  ← Step 5 makes this work
  terraform plan  → uses ARM secrets from Step 6
  Publishes artifact
                          │
                          ▼
Step 9 creates:  Release Pipeline → terraform apply
                          │
                          ▼
terraform apply runs → creates rg-mcp-dev → writes terraform.tfstate
                                             to samcpterraformstate/tfstate/
```

Every downstream step depends on the storage account being present.
This is why Step 5 is the first step in Phase 2.

---

## 10. Security Notes

| Item | Handling |
|------|---------|
| ARM_CLIENT_SECRET | In memory only — passed via PowerShell variable, never written to file |
| Storage Account Access | Private — no public blob access |
| State File Contents | Contains resource IDs, not secrets — ARM credentials are NOT in state |
| Container Access Policy | Authenticated via Service Principal only |

---

## 11. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-004_repository_and_pipeline_steps.md | Full 13-step plan |
| TDD-008_how_to_push_pipeline_file.md | Phase 1 complete — pipeline file explained |
| CHECKLIST-005_step04_pipeline_file_pushed.md | Step 4 Done — current state |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_180000_tdd_009_why_and_what_storage_account | 2026-06-03 | Dev DevOps Agent | Initial creation — pre-execution design document for Step 5 |
