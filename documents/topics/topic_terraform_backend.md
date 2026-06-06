# Topic: Terraform Backend — Remote State Storage
**Category:** Terraform Core Concepts  
**Encountered in:** Step 5 (Bootstrap Problem), files/main.tf

---

## What is Terraform State?

Every time Terraform runs, it records what resources it created in a **state file** (`terraform.tfstate`). This JSON file is Terraform's memory — it maps your `.tf` code to real Azure resources.

Without state:
- Terraform cannot know what already exists
- Every `terraform apply` would try to create everything again
- Drift detection (what changed outside Terraform) is impossible

---

## Local State vs Remote State

| | Local State | Remote State |
|-|-------------|--------------|
| Location | `terraform.tfstate` on your machine | Azure Blob Storage (or other backend) |
| Team use | Only one person — no sharing | Multiple pipelines / people can use |
| Pipeline use | Destroyed when agent VM is recycled | Persists between pipeline runs |
| Locking | No locking — concurrent runs corrupt state | Azure Blob supports state locking |
| Backup | You manage it | Azure Storage replication handles it |

**For CI/CD pipelines, remote state is mandatory.**

---

## How the Backend Block Works

In `files/main.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "samcpterraformstate"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}
```

| Field | Meaning |
|-------|---------|
| `resource_group_name` | Azure RG that owns the storage account |
| `storage_account_name` | The storage account holding state files |
| `container_name` | The blob container (like a folder) |
| `key` | The filename of the state blob |

When you run `terraform init`, Terraform connects to this backend and uses it for all subsequent operations.

---

## State Locking

When a pipeline runs `terraform apply`, Azure Blob Storage automatically locks the state file. If another pipeline tries to run simultaneously, it waits (or fails with a lock error). This prevents two pipelines from corrupting state at the same time.

---

## What Happens Without a Backend Block

No `backend` block = **local state**. For the MCPBootstrap repository, this is intentional:

- MCPBootstrap creates the storage account that Terraform needs for remote state
- MCPBootstrap cannot use that storage account as its own backend (it doesn't exist yet)
- Solution: MCPBootstrap uses local state + publishes `terraform.tfstate` as a pipeline artifact

See: `topic_bootstrap_problem.md` and `topic_pipeline_artifact_pattern.md`
