---
name: NOTE-029_state_fix_option_a_publish_artifact
description: Option A — share terraform.tfstate between apply and destroy pipelines via fixed path on VIDHYA disk; quick fix, no main.tf change required
metadata:
  type: project
---

# NOTE-029 — State Fix Option A: Fixed Disk Path on VIDHYA
**Date:** 2026-06-08  
**Context:** Destroy pipeline has no access to terraform.tfstate — Option A fixes this using a fixed path on VIDHYA's local disk  
**Effort:** Low  
**Recommended for:** Quick fix / learning environment only

---

## Why Fixed Disk Path (Not ADO Artifact Publish)

The original design for Option A described using `Publish Build Artifacts` + linking the apply release pipeline as an artifact source in the destroy pipeline.

**This does not work via the ADO REST API.** The API rejects all release-pipeline-as-artifact-source type strings (`releaseArtifact`, `Release`, etc.). None are registered as valid artifact types in this org.

Since both `RP_MCPDevOps01_Pipelines` (apply) and `RP_MCPDevOps01_Destroy` (destroy) run on the **same agent (VIDHYA, pool MCP_VISH)**, a fixed path on VIDHYA's disk is simpler and equally effective.

---

## The Fix

### Apply Pipeline (`RP_MCPDevOps01_Pipelines`) — Task 4 added

After `terraform apply` writes `terraform.tfstate`, Task 4 saves it to a fixed location:

| Field | Value |
|-------|-------|
| Task | Command Line (script) |
| Display name | `Save Terraform State` |
| Script | See below |
| Working dir | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |

```batch
if not exist C:\terraform-state\mcpdevops01 mkdir C:\terraform-state\mcpdevops01
copy /Y "$(System.DefaultWorkingDirectory)\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate" "C:\terraform-state\mcpdevops01\terraform.tfstate"
```

---

### Destroy Pipeline (`RP_MCPDevOps01_Destroy`) — Task 2 added + commandOptions fixed

Before `terraform init`, Task 2 restores the state file into the working directory:

| Field | Value |
|-------|-------|
| Task | Command Line (script) |
| Display name | `Restore Terraform State` |
| Script | See below |
| Working dir | `$(System.DefaultWorkingDirectory)/_001_RG_MCPDevOps01_Init/terraform-plan` |

```batch
copy /Y "C:\terraform-state\mcpdevops01\terraform.tfstate" "$(System.DefaultWorkingDirectory)\_001_RG_MCPDevOps01_Init\terraform-plan\terraform.tfstate"
```

**commandOptions on Terraform Destroy task (also fixed):**
```
-auto-approve -var="client_id=$(ARM_CLIENT_ID)" -var="client_secret=$(ARM_CLIENT_SECRET)" -var="tenant_id=$(ARM_TENANT_ID)" -var="subscription_id=$(ARM_SUBSCRIPTION_ID)"
```

---

## Final Task Order

```
RP_MCPDevOps01_Pipelines (apply) — revision 12:
  1. Install Terraform 1.7.5
  2. Terraform Init      (script: terraform init)
  3. Terraform Apply     (TerraformTaskV4)
  4. Save Terraform State (script: copy to C:\terraform-state\mcpdevops01\)  ← NEW

RP_MCPDevOps01_Destroy — revision 4:
  1. Install Terraform 1.7.5
  2. Restore Terraform State (script: copy from C:\terraform-state\mcpdevops01\)  ← NEW
  3. Terraform Init      (script: terraform init)
  4. Terraform Destroy   (TerraformTaskV4, -var flags, no tfplan path)      ← FIXED
```

---

## Run Order

```
1. Re-run RP_MCPDevOps01_Pipelines (apply)
   └── terraform apply runs → writes terraform.tfstate
   └── Task 4 copies state to C:\terraform-state\mcpdevops01\terraform.tfstate

2. Create release in RP_MCPDevOps01_Destroy
   └── Task 2 copies state from C:\terraform-state\mcpdevops01\ into working dir
   └── terraform init initialises with local state
   └── terraform destroy reads state → destroys resources
```

---

## Limitations

| Limitation | Detail |
|-----------|--------|
| VIDHYA-only | State stored on VIDHYA's local disk — only works because both pipelines use MCP_VISH pool |
| No concurrent protection | Two runs could overwrite state simultaneously |
| Not portable | If VIDHYA's disk is wiped, state is lost |
| Workaround, not architecture | Azure Storage backend (Option B) is the correct long-term solution |

---

## Related Notes

- [[NOTE-028_destroy_pipeline_fix_plan]] — overall fix plan; Option A vs Option B comparison
- [[NOTE-030_state_fix_option_b_remote_backend]] — Option B: proper remote backend solution
- [[NOTE-031_why_publish_state_from_apply_pipeline]] — why state only exists after apply runs
- [[NOTE-032_option_a_to_option_b_migration]] — migration path from Option A to Option B
- [[NOTE-024_terraform_state_file_local_path]] — current state file location on VIDHYA
