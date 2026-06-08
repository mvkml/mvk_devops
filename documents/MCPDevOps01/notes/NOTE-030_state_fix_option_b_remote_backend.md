---
name: NOTE-030_state_fix_option_b_remote_backend
description: Option B — migrate terraform state to Azure Storage remote backend (mcptfstate2ea7f68f); proper long-term fix; requires main.tf change + terraform init -migrate-state
metadata:
  type: project
---

# NOTE-030 — State Fix Option B: Remote Backend (Recommended)
**Date:** 2026-06-08  
**Context:** Destroy pipeline has no access to terraform.tfstate — Option B migrates state to the Azure Storage account created by Release-3  
**Effort:** Medium  
**Recommended for:** Long-term correct architecture

---

## Why This Is the Right Fix

The 3 resources created by Release-3 were built **specifically to hold terraform state**:

| Resource | Name | Purpose |
|----------|------|---------|
| Resource group | `rg-terraform-state` | Container for state infrastructure |
| Storage account | `mcptfstate2ea7f68f` | Stores state blobs |
| Storage container | `tfstate` | Holds `.tfstate` files |

Migrating to remote backend uses these resources as intended.  
State becomes accessible from any pipeline run, any agent, any machine.

---

## How Remote Backend Works

```
terraform init / apply / destroy
  └── reads/writes state to:
        https://mcptfstate2ea7f68f.blob.core.windows.net/tfstate/mcpdevops01.tfstate
```

Instead of a local file on VIDHYA's disk, state lives in Azure — persistent, versioned, locked.

---

## Step-by-Step Migration

### Step 1 — Update `main.tf` — Add Backend Block

Open `main.tf` in the MCPDevOps01 repo and add the `backend` block inside `terraform {}`:

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "mcptfstate2ea7f68f"
    container_name       = "tfstate"
    key                  = "mcpdevops01.tfstate"
  }
}
```

> `key` is the blob name inside the container. Use a descriptive name per environment/workspace.

---

### Step 2 — Commit and Push to MCPDevOps01 Repo

```
git add terraform/main.tf
git commit -m "Add azurerm remote backend for terraform state"
git push origin main
```

---

### Step 3 — Migrate Local State to Azure Storage (on VIDHYA)

On the VIDHYA machine, navigate to the terraform working directory and run:

```powershell
cd "C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan"
terraform init -migrate-state
```

Terraform will prompt:
```
Do you want to copy existing state to the new backend?
  Enter a value: yes
```

Type `yes` — state moves from local `terraform.tfstate` → Azure Storage blob `mcpdevops01.tfstate`.

---

### Step 4 — Verify State in Azure Storage

```powershell
# Check the blob exists
az storage blob list `
  --account-name mcptfstate2ea7f68f `
  --container-name tfstate `
  --output table
```

Expected output:
```
Name                    Blob Type    Blob Tier
----------------------  -----------  ----------
mcpdevops01.tfstate     BlockBlob    Hot
```

---

### Step 5 — Add Backend Auth to Pipelines

Both `001_RG_MCPDevOps01_Init` (build) and `RP_MCPDevOps01_Destroy` (release) need credentials to access Azure Storage.

Add to `terraform-secret-vars` variable group (or pipeline variables):

| Variable | Value | Purpose |
|----------|-------|---------|
| `ARM_ACCESS_KEY` | Storage account access key | Authenticates terraform to Azure Storage backend |

**Get the access key:**
```powershell
az storage account keys list `
  --resource-group rg-terraform-state `
  --account-name mcptfstate2ea7f68f `
  --query "[0].value" -o tsv
```

Add to `terraform init` command in pipeline:

```yaml
- script: terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"
  displayName: 'Terraform Init'
  workingDirectory: '$(TF_WORKING_DIR)'
```

> Alternatively, `environmentServiceNameAzureRM` on TerraformTaskV4 can handle backend auth automatically if the service connection has Storage Blob Data Contributor on the storage account.

---

## Pipeline Changes After Migration

### Build Pipeline (`003_Pipeline_RG_MCPDevOps01_init.yml`) — no structural change
- `terraform init` now initialises with remote backend
- `terraform plan` reads state from Azure Storage

### Apply Release Pipeline (`RP_MCPDevOps01_Pipelines`) — no structural change
- `terraform apply` reads + writes state to Azure Storage
- No need to publish state artifact (state always in Azure)

### Destroy Release Pipeline (`RP_MCPDevOps01_Destroy`) — no structural change
- `terraform destroy` reads state from Azure Storage
- State always available regardless of which agent or run

---

## State Locking with Remote Backend

Azure Storage backend uses **blob leases** for state locking:
- When any terraform command runs, it acquires a lease on the blob
- No two pipeline runs can modify state simultaneously
- Lease is released when command completes
- If a pipeline crashes mid-run, the lease expires automatically (60s default)

---

## Comparison with Option A

| | Option A (Publish Artifact) | Option B (Remote Backend) |
|--|---|---|
| Effort | Low | Medium |
| State location | ADO artifact (ephemeral) | Azure Storage (persistent) |
| State locking | None | Yes (blob lease) |
| Accessible from any agent | No | Yes |
| Uses storage account created | No | **Yes — as intended** |
| Long-term correct | No | **Yes** |

---

## Related Notes

- [[NOTE-028_destroy_pipeline_fix_plan]] — overall fix plan; Option A vs Option B comparison
- [[NOTE-029_state_fix_option_a_publish_artifact]] — Option A: quick fix via publish artifact
- [[NOTE-024_terraform_state_file_local_path]] — current local state file to be migrated
- [[NOTE-018_state_drift_manual_delete]] — state drift behaviour
