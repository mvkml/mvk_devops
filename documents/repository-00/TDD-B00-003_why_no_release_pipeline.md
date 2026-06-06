# TDD-B00-003 — Why MCPBootstrap Has No Release Pipeline
**Version:** 20260604_005537_why_no_release_pipeline  
**Repository:** MCPBootstrap (Repository 0)  
**Type:** Architectural Decision Record

---

## The Question

> "We created a Build Pipeline for MCPBootstrap. Once we execute this Build Pipeline it will create the Resource Group. But what about the Release Pipeline in Repository 0 — do we not need a Release Pipeline?"

---

## The Answer: No Release Pipeline Needed for MCPBootstrap

MCPBootstrap uses a **Build Pipeline only**. The `terraform apply` runs directly inside the Build YAML with `-auto-approve`. There is no separate Release Pipeline and no Manual Approval Gate.

---

## Why

### 1. The YAML Already Includes Apply

`azure-pipelines-bootstrap.yml` runs the full sequence in a single Build stage:

```
terraform init → terraform validate → terraform apply -auto-approve → publish artifact
```

There is no Plan-only stage. Apply happens automatically in the same pipeline run.

### 2. Low Risk — Fixed, Known Resources

MCPBootstrap creates exactly **3 resources** — nothing more, nothing less:

| Resource | Name | Type |
|----------|------|------|
| Resource Group | `rg-terraform-state` | Azure Resource Group |
| Storage Account | `samcpterraformstate` | Azure Storage Account |
| Blob Container | `tfstate` | Azure Storage Container |

These are fixed in the Terraform code. There is no risk of accidentally creating or deleting production infrastructure.

### 3. Not Production Infrastructure

`rg-terraform-state` is **backend plumbing** — it holds Terraform state files. It is not customer-facing, not a production service, and not part of the application. Human approval before creating a storage account would add process overhead with no real safety benefit.

### 4. Runs Rarely

MCPBootstrap is not a continuous delivery pipeline. It runs:
- Once when the project is first set up
- Only again if the state storage needs to be deleted and recreated

It is not triggered on every code merge like MCPDevOps.

---

## Comparison: MCPBootstrap vs MCPDevOps Pipeline Structure

| Aspect | MCPBootstrap (Repo 0) | MCPDevOps (Repo 1) |
|--------|----------------------|---------------------|
| Pipeline type | Build only | Build + Release |
| terraform plan | No separate plan stage | Build Pipeline produces plan artifact |
| terraform apply | Inside Build YAML (`-auto-approve`) | Release Pipeline (behind Manual Approval Gate) |
| Manual Approval Gate | No | Yes — human must approve before apply |
| Run frequency | Rarely (once or when recreating state storage) | Every code merge |
| Risk of apply | Low — 3 fixed backend resources | Higher — production project infrastructure |
| What it creates | `rg-terraform-state` + `samcpterraformstate` + `tfstate` container | `rg-mcp-dev` (project resource group) |

---

## The Rule of Thumb

```
Does the pipeline touch PRODUCTION infrastructure?
│
├── YES → Build Pipeline (terraform plan only)
│          +
│         Release Pipeline (terraform apply behind Manual Approval Gate)
│          ← MCPDevOps (Repository 1)
│
└── NO  → Build Pipeline only (terraform apply -auto-approve inside)
           ← MCPBootstrap (Repository 0)
```

---

## End-to-End Picture

```
MCPBootstrap-CI  (Build Pipeline — one stage)
  terraform init
  terraform validate
  terraform apply -auto-approve
  publish terraform.tfstate as pipeline artifact
        │
        ▼
  Azure: rg-terraform-state + samcpterraformstate + tfstate container created


MCPDevOps-CI     (Build Pipeline)       MCPDevOps-CD  (Release Pipeline)
  terraform init                              ↓
  terraform validate             [Manual Approval Gate — human reviews plan]
  terraform plan                              ↓
  publish plan artifact          terraform apply
        │                               │
        ▼                               ▼
  Plan artifact in Azure DevOps   Azure: rg-mcp-dev created
```

---

## Summary

MCPBootstrap is bootstrap infrastructure — created once, low risk, fixed scope. A Release Pipeline with a Manual Approval Gate would add unnecessary process for no safety gain. The Build Pipeline alone is the complete CI/CD for Repository 0.

MCPDevOps is where the Release Pipeline + Manual Approval Gate matters — it governs production infrastructure changes.
