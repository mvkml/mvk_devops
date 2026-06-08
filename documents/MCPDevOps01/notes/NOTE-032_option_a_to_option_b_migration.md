---
name: NOTE-032_option_a_to_option_b_migration
description: Migration path from Option A (publish state artifact) to Option B (remote backend) — what to undo, what to add, pipeline changes, and migration steps on VIDHYA
metadata:
  type: project
---

# NOTE-032 — Migrating from Option A to Option B
**Date:** 2026-06-08  
**Context:** Option A is implemented first as a working shortcut. This note documents the full migration to Option B (remote backend) when ready — what to undo from Option A, what Option B requires, and the correct run order.

---

## What Option A Added (things to undo or replace)

### In `RP_MCPDevOps01_Pipelines` (apply release pipeline)
- Task 4: `Publish Build Artifacts` → artifact name `terraform-state`

### In `RP_MCPDevOps01_Destroy` (destroy release pipeline)
- Artifact source: `_RP_MCPDevOps01_Pipelines` (terraform-state)
- Working directory changed to: `$(System.DefaultWorkingDirectory)/_RP_MCPDevOps01_Pipelines/terraform-state`

---

## What Option B Requires

### 1 — `main.tf` backend block (new)

Add inside `terraform {}` in `main.tf`:

```hcl
backend "azurerm" {
  resource_group_name  = "rg-terraform-state"
  storage_account_name = "mcptfstate2ea7f68f"
  container_name       = "tfstate"
  key                  = "mcpdevops01.tfstate"
}
```

### 2 — Variable group `terraform-secret-vars` — new variable

| Variable | Value | Purpose |
|----------|-------|---------|
| `ARM_ACCESS_KEY` | Storage account access key | Authenticates terraform to Azure Storage backend |

### 3 — `terraform init` command in both pipelines — add backend-config flag

```
terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"
```

---

## Migration Steps (in order)

### Step 1 — Get Storage Access Key

On VIDHYA or local machine:
```powershell
az storage account keys list `
  --resource-group rg-terraform-state `
  --account-name mcptfstate2ea7f68f `
  --query "[0].value" -o tsv
```

Add the returned key as `ARM_ACCESS_KEY` in `terraform-secret-vars` variable group (mark as secret).

---

### Step 2 — Update `main.tf` — Add Backend Block

In the MCPDevOps01 repo, add backend block to `main.tf` (see above).

Commit and push:
```
git add terraform/main.tf
git commit -m "Migrate terraform state to azurerm remote backend"
git push origin main
```

---

### Step 3 — Migrate Local State to Azure Storage (on VIDHYA)

> Do this BEFORE running any pipeline — state must move before pipelines use the new backend.

On VIDHYA, navigate to the terraform working directory:
```powershell
cd "C:\azagent\A1\_work\r1\a\_001_RG_MCPDevOps01_Init\terraform-plan"
terraform init -migrate-state -backend-config="access_key=<ARM_ACCESS_KEY>"
```

When prompted:
```
Do you want to copy existing state to the new backend?
  Enter a value: yes
```

Type `yes` — state moves from local `terraform.tfstate` → Azure Storage blob `mcpdevops01.tfstate`.

---

### Step 4 — Verify State Blob in Azure Storage

```powershell
az storage blob list `
  --account-name mcptfstate2ea7f68f `
  --container-name tfstate `
  --output table
```

Expected:
```
Name                    Blob Type
----------------------  ----------
mcpdevops01.tfstate     BlockBlob
```

---

### Step 5 — Undo Option A Changes in Apply Pipeline

In `RP_MCPDevOps01_Pipelines` → Edit → Tasks → Stage 1:

- **Remove Task 4** (Publish Build Artifacts → terraform-state)
- **Update Task 2** (Init) commandOptions: `terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"`

---

### Step 6 — Undo Option A Changes in Destroy Pipeline

In `RP_MCPDevOps01_Destroy` → Edit:

- **Remove artifact source** `_RP_MCPDevOps01_Pipelines` (terraform-state)
- **Revert working directory** in Task 2 (Init) and Task 3 (Destroy) back to:
  ```
  $(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan
  ```
- **Update Task 2** (Init) commandOptions: `terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"`

---

### Step 7 — Re-run Build Pipeline

Run `001_RG_MCPDevOps01_Init` → picks up updated `main.tf` with backend block → publishes new `terraform-plan` artifact.

---

### Step 8 — Create New Release in Apply Pipeline

`RP_MCPDevOps01_Pipelines` → Create release → approve → deploy.  
`terraform apply` now reads/writes state from Azure Storage.

---

### Step 9 — Run Destroy Pipeline

`RP_MCPDevOps01_Destroy` → Create release → approve → deploy.  
`terraform destroy` reads state from Azure Storage automatically — no artifact needed.

---

## Pipeline State After Full Option B Migration

```
RP_MCPDevOps01_Pipelines (apply):
  ├── 1. Install Terraform 1.7.5
  ├── 2. terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"
  └── 3. terraform apply (TerraformTaskV4) — state written to Azure Storage

RP_MCPDevOps01_Destroy (destroy):
  ├── 1. Install Terraform 1.7.5
  ├── 2. terraform init -backend-config="access_key=$(ARM_ACCESS_KEY)"
  └── 3. terraform destroy (TerraformTaskV4) — state read from Azure Storage
```

No publish step. No extra artifact source. State always in Azure.

---

## Why Option B Is Better Than Option A

| | Option A | Option B |
|--|---------|---------|
| State location | ADO artifact (ephemeral) | Azure Storage (persistent) |
| State locking | None | Yes (blob lease) |
| Works across agents | No | Yes |
| Uses storage account created | No | Yes — as intended |
| Pipeline complexity | Higher (extra publish + artifact) | Lower (no extra steps) |

---

## Related Notes

- [[NOTE-029_state_fix_option_a_publish_artifact]] — Option A full implementation
- [[NOTE-030_state_fix_option_b_remote_backend]] — Option B full implementation reference
- [[NOTE-028_destroy_pipeline_fix_plan]] — overall fix plan and decision context
- [[NOTE-024_terraform_state_file_local_path]] — current local state file to migrate
