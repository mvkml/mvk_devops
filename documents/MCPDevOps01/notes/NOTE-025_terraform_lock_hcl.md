---
name: NOTE-025_terraform_lock_hcl
description: What .terraform.lock.hcl is — provider version lock file, not state lock; created by terraform init; should be committed to git
metadata:
  type: project
---

# NOTE-025 — `.terraform.lock.hcl` — Provider Version Lock File
**Date:** 2026-06-08  
**Context:** Seen in VIDHYA agent working directory after Release-3; not related to Terraform state

---

## What It Is

`.terraform.lock.hcl` locks the **provider version** so every pipeline run and every developer uses the exact same provider binary.

---

## What It Contains

```hcl
provider "registry.terraform.io/hashicorp/azurerm" {
  version     = "3.117.0"
  constraints = "~> 3.0"
  hashes = [
    "h1:abc123def456...",    ← SHA256 checksum of the downloaded binary
    "zh:789xyz...",
  ]
}
```

---

## Why It Exists

Without the lock file, `terraform init` downloads the **latest** matching version each time:

```
constraints = "~> 3.0"  →  could download 3.100, 3.110, 3.117 on different runs
```

With `.terraform.lock.hcl`, it always downloads exactly `3.117.0` — the version that was tested.

---

## Who Creates It

```
terraform init
  └── downloads azurerm provider 3.117.0
  └── writes .terraform.lock.hcl   ← locks to that exact version + checksum
```

---

## Should It Be Committed to Git?

**Yes** — commit `.terraform.lock.hcl` to git so:
- Pipeline always uses the same provider version as local machine
- No surprise breaking changes from provider upgrades

---

## Analogy

| Tool | Lock file equivalent |
|------|---------------------|
| Terraform | `.terraform.lock.hcl` |
| npm | `package-lock.json` |
| pip | `requirements.txt` (pinned versions) |
| NuGet | `packages.lock.json` |

---

## Not the Same as State Lock

There are two different "lock" concepts in Terraform — do not confuse them:

| Lock type | File | Purpose | Related to state? |
|-----------|------|---------|-------------------|
| Provider lock | `.terraform.lock.hcl` | Pins provider version + checksum | NO |
| State lock | `.terraform.tfstate.lock.info` | Prevents concurrent apply | YES (temporary) |

The state lock file only exists **while apply is running** — it is deleted automatically when apply completes.  
For remote backends (Azure Storage), state lock is handled via blob lease — no file needed.

---

## Related Notes

- [[NOTE-024_terraform_state_file_local_path]] — full file listing on VIDHYA agent; terraform.tfstate is the state file
- [[NOTE-018_state_drift_manual_delete]] — state drift and how terraform apply self-heals
