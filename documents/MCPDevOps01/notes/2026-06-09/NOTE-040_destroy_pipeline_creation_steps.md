---
name: note-040-destroy-pipeline-creation-steps
description: "Step-by-step instructions to create RP_MCPDevOps01_Destroy as Classic Release Pipeline in ADO"
metadata:
  type: project
  originSessionId: current
---

# NOTE-040 — Destroy Pipeline Creation Steps
**Date:** 2026-06-09  
**Context:** Creating destroy pipeline as Classic Release Pipeline in Azure DevOps

---

## Step 1 — Navigate to Releases

1. ADO → project `MCPDevOps01`
2. Left menu → **Pipelines → Releases**
3. Click **New pipeline** (top right)
4. Select **Empty job** template
5. Rename stage to `Destroy`
6. Click **Save** → name it `RP_MCPDevOps01_Destroy`

---

## Step 2 — Add Artifact

1. Click **Add an artifact** (+ icon, left side)
2. Source type: **Build**
3. Project: `MCPDevOps01`
4. Source (build pipeline): `001_RG_MCPDevOps01_Init`
5. Default version: **Latest**
6. Click **Add**
7. Click **lightning bolt** icon on artifact → **disable** CD trigger (destroy must NOT run automatically)

---

## Step 3 — Add Approval Gate

1. Click **lightning bolt** icon on `Destroy` stage box
2. **Pre-deployment approvals** → toggle ON
3. Approvers → add your name
4. Click **Save**

---

## Step 4 — Link Variable Group

1. Click **Variables** tab (top)
2. Click **Variable groups**
3. Click **Link variable group**
4. Select `terraform-secret-vars`
5. Click **Link**
6. Click **Save**

---

## Step 5 — Add Tasks

Click **Tasks** tab → **Destroy** stage → **Agent job** → click **+** to add:

### Task 1 — Terraform Installer
- Search: `Terraform installer`
- Version: `1.7.5`

### Task 2 — Terraform Init
- Search: `Command line`
- Script:
```
terraform init -input=false
```
- Working directory: `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan`

### Task 3 — Terraform Destroy
- Search: `Terraform` → select `TerraformTaskV4@4`
- Command: `destroy`
- Working directory: `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan`
- Command options:
```
-auto-approve
-var="client_id=$(ARM_CLIENT_ID)"
-var="client_secret=$(ARM_CLIENT_SECRET)"
-var="tenant_id=$(ARM_TENANT_ID)"
-var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
```
- Azure subscription: `azure-sc-terraform`

---

## Artifact Path on VIDHYA

When release runs, artifact downloads to:
```
$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan/
```
This contains: main.tf, variables.tf, .terraform/, .terraform.lock.hcl  
terraform destroy uses .tf files + provider from here, reads state from VIDHYA archive path.

---

## Key Differences vs Release (Apply) Pipeline

| | Apply Pipeline | Destroy Pipeline |
|--|----------------|-----------------|
| CD trigger | YES (auto on new build) | NO (manual only) |
| Command | `apply tfplan` | `destroy -auto-approve` |
| Needs tfplan? | YES | NO — reads state directly |
| Writes state? | YES — adds resources | YES — empties state |

---

## Step 6 — Save and Run

1. Click **Save**
2. Click **Create release** manually
3. Approve at gate
4. Monitor destroy task — should delete all 3 resources

---

## Related Notes
- [[NOTE-038_release_pipeline_summary]] — apply pipeline for comparison
- [[NOTE-039_state_archive_vidhya]] — state file that destroy reads
- [[NOTE-027_destroy_pipeline_review]] — earlier destroy pipeline issues
- [[NOTE-028_destroy_pipeline_fix_plan]] — earlier fix plan
