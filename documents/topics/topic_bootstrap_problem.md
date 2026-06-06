# Topic: The Bootstrap Problem — Terraform State Circular Dependency
**Category:** Terraform / CI/CD Architecture  
**Encountered in:** Step 5 design — led to creation of Repository 0 (MCPBootstrap)

---

## The Problem in One Sentence

Terraform needs a storage account to store its state file — but Terraform cannot create that storage account because it has nowhere to store state yet.

---

## The Circular Dependency

```
Terraform apply needs → remote state backend (Azure Blob Storage)
                                    ↑
                        But that storage doesn't exist yet
                                    ↑
                        Terraform needs to CREATE it
                                    ↑
                        But Terraform needs remote state to run apply
                                    ↑
                              ... infinite loop
```

---

## Why You Cannot Just Run Terraform Once to Create Everything

If you add the `backend "azurerm"` block to the same Terraform code that creates the storage account:

1. `terraform init` tries to connect to the backend → **fails** (storage doesn't exist)
2. You cannot run `terraform apply` without `terraform init` succeeding
3. Dead end.

---

## Common Solutions

| Approach | Description | Problem |
|----------|-------------|---------|
| Manual Azure CLI | Run `az storage account create` once before Terraform | One-off script — not repeatable IaC |
| PowerShell one-off | Same as above with PowerShell | Same problem — not stored as code |
| **Repository 0 (this project)** | Separate Terraform repo with NO backend block, uses local state | Repeatable IaC — can delete and recreate |
| Terraform Cloud | Cloud-managed state — no bootstrap needed | Requires Terraform Cloud account |

---

## This Project's Solution: Repository 0 (MCPBootstrap)

A **separate Git repository** (MCPBootstrap) contains Terraform code that:

1. Has **no** `backend` block → uses local state
2. Creates: `rg-terraform-state` + `samcpterraformstate` + `tfstate` container
3. Publishes `terraform.tfstate` as a **pipeline artifact** (so state survives between runs)

Once MCPBootstrap runs successfully, the storage account exists. Then MCPDevOps can use it as a remote backend.

```
MCPBootstrap pipeline runs first
    → Creates rg-terraform-state
    → Creates samcpterraformstate storage account
    → Creates tfstate container
    → Publishes terraform.tfstate as artifact

MCPDevOps pipeline runs second
    → terraform init connects to samcpterraformstate successfully
    → terraform apply creates rg-mcp-dev
```

---

## Why Repository 0 Is Better Than a One-Off Script

| Criterion | PowerShell One-Off | Repository 0 (MCPBootstrap) |
|-----------|-------------------|------------------------------|
| Repeatable | No — script lost after run | Yes — code in Git |
| Delete & recreate | Manually rewrite script | `terraform destroy` then re-run pipeline |
| Audit trail | None | Git commit history |
| Drift detection | None | `terraform plan` shows drift |
| Team knowledge | Who ran what script? | Pipeline run history in Azure DevOps |

---

## The Two Resource Groups

| Resource Group | Creator | Purpose |
|---------------|---------|---------|
| `rg-terraform-state` | MCPBootstrap (Repo 0) | Holds the state storage account |
| `rg-mcp-dev` | MCPDevOps (Repo 1) | The actual project infrastructure |
