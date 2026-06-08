---
name: NOTE-031_why_publish_state_from_apply_pipeline
description: Why terraform.tfstate must be published from the apply release pipeline — state is written by apply, not the build pipeline, so the build artifact never contains it
metadata:
  type: project
---

# NOTE-031 — Why We Publish State from the Apply Release Pipeline
**Date:** 2026-06-08  
**Context:** Clarification on Option A (NOTE-029) — why the publish step belongs in `RP_MCPDevOps01_Pipelines` and not the build pipeline

---

## What Each Pipeline Produces

```
Build pipeline (001_RG_MCPDevOps01_Init)
  └── runs: terraform plan
  └── publishes artifact: terraform-plan/
        ├── main.tf
        ├── variables.tf
        ├── outputs.tf
        ├── terraform.tfvars
        ├── .terraform.lock.hcl
        └── tfplan          ← plan binary
        (NO terraform.tfstate — resources not created yet)

Apply release pipeline (RP_MCPDevOps01_Pipelines)
  └── downloads: terraform-plan artifact
  └── runs: terraform apply
  └── terraform.tfstate is WRITTEN HERE for the first time
  └── stays on VIDHYA's local disk — nothing publishes it
```

---

## Why the Build Artifact Has No State File

`terraform.tfstate` records the resources that **actually exist in Azure**.

At build pipeline time, `terraform plan` has only calculated what *would* be created — nothing is created yet. There is no state to record. The state file does not exist until `terraform apply` runs.

This means:
- The build artifact (`terraform-plan/`) will **never** contain `terraform.tfstate`
- State only appears **after** the apply release pipeline runs
- The only pipeline that has the state file is `RP_MCPDevOps01_Pipelines`

---

## Why Destroy Cannot Find the State

When `RP_MCPDevOps01_Destroy` runs, it downloads the build artifact (`_001_RG_MCPDevOps01_Init/terraform-plan`).  
That artifact was created **before apply ever ran** — it contains no state file.

```
Destroy pipeline downloads:
  _001_RG_MCPDevOps01_Init/terraform-plan/
    ├── main.tf
    ├── tfplan
    └── (no terraform.tfstate)

terraform destroy reads state → finds nothing → destroys nothing
```

---

## Option A Fix: Publish State from Apply Pipeline

Because `RP_MCPDevOps01_Pipelines` (apply) is the pipeline that creates `terraform.tfstate`, the publish step must go there — after `terraform apply` completes.

```
RP_MCPDevOps01_Pipelines (apply) — after fix:
  ├── 1. Install Terraform
  ├── 2. terraform init
  ├── 3. terraform apply  ← terraform.tfstate written here
  └── 4. Publish Build Artifacts → terraform-state  ← captures state immediately after apply
```

The destroy pipeline then downloads `terraform-state` artifact (from apply pipeline) instead of the build artifact — and finds `terraform.tfstate` inside.

---

## Option B Eliminates This Entirely

With remote backend (Option B), `terraform apply` writes state directly to Azure Storage.  
Destroy reads state from Azure Storage automatically.  
No publish step needed anywhere — the problem does not exist.

---

## Related Notes

- [[NOTE-029_state_fix_option_a_publish_artifact]] — full Option A implementation steps
- [[NOTE-030_state_fix_option_b_remote_backend]] — Option B: remote backend eliminates this problem
- [[NOTE-024_terraform_state_file_local_path]] — where state file lives on VIDHYA after apply
- [[NOTE-028_destroy_pipeline_fix_plan]] — overall fix plan
