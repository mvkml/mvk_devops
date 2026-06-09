---
name: note-036-tfplan-naming-convention
description: "tfplan is a user-chosen name not built-in; enterprise naming convention uses project/environment prefix"
metadata:
  type: project
  originSessionId: current
---

# NOTE-036 — tfplan Naming Convention
**Date:** 2026-06-09  
**Context:** Understanding tfplan — built-in or user-named? Enterprise naming conventions.

---

## Is tfplan a Built-in Name?

No. `tfplan` is a name WE chose via the `-out` flag:
```
terraform plan -out=$(TF_WORKING_DIR)/tfplan
```

Could be any name:
```
terraform plan -out=myplan
terraform plan -out=plan.out
terraform plan -out=tfplan        ← what we use
```

---

## What tfplan Is

| Property | Value |
|----------|-------|
| Format | Binary — terraform's own internal format |
| Human-readable? | No — use `terraform show tfplan` to view |
| Created by | `terraform plan -out=<name>` |
| Consumed by | `terraform apply <name>` |

---

## Enterprise Naming Convention

In enterprise setups with multiple projects/environments on same agent:

**Our current (single project — acceptable):**
```
artifact: terraform-plan
file:     tfplan
```

**Enterprise style (multiple projects):**
```
artifact: terraform-plan-mcpdevops01-prod
file:     mcpdevops01_prod_tfplan

artifact: terraform-plan-mcpdevops01-dev
file:     mcpdevops01_dev_tfplan
```

**Pattern:** `<project_name>_<environment>_tfplan`

---

## Why It Matters

Multiple projects on same agent → same artifact name = confusion.  
Prefixing with project/environment makes it immediately clear which plan belongs to which deployment.

---

## Related Notes
- [[NOTE-035_build_pipeline_folder_structure]] — artifact structure and contents
- [[NOTE-033_state_flow_clarification]] — tfplan role in state flow
