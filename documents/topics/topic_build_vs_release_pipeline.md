# Topic: Build Pipeline vs Release Pipeline — When to Use Each
**Category:** Azure DevOps CI/CD Architecture  
**Encountered in:** MCPBootstrap design decision — why no Release Pipeline for Repo 0

---

## What is a Build Pipeline?

A **Build Pipeline** (CI — Continuous Integration) is triggered automatically when code is pushed to a repository. It compiles, tests, validates, and produces an **artifact** (a deployable output).

In a Terraform project:
- Build Pipeline runs `terraform init` + `terraform validate` + `terraform plan`
- Publishes the plan output as an artifact for the Release Pipeline to consume

---

## What is a Release Pipeline?

A **Release Pipeline** (CD — Continuous Delivery/Deployment) takes an artifact from a Build Pipeline and deploys it to an environment. It can include approval gates, environment checks, and staged rollouts.

In a Terraform project:
- Release Pipeline downloads the plan artifact
- Waits for a human to approve (Manual Approval Gate)
- Runs `terraform apply` to make real changes in Azure

---

## When to Use Build Only vs Build + Release

| Scenario | Pattern | Reason |
|----------|---------|--------|
| Bootstrap / one-off infra setup | Build only (`apply -auto-approve` inside) | Low risk, fixed resources, runs rarely |
| Production infrastructure changes | Build + Release with approval gate | High risk, human must review plan before apply |
| Application deployment (containers, app services) | Build + Release with staged environments | Multiple environments (dev → staging → prod) |
| Automated testing infra | Build only | Ephemeral — created and destroyed per run |

---

## The Manual Approval Gate

A Manual Approval Gate in a Release Pipeline pauses execution and sends a notification to designated approvers. The pipeline continues only after a human clicks Approve.

```
Build Pipeline runs
  → terraform plan output published as artifact
  → Release Pipeline triggered
      → [PAUSE — Manual Approval Gate]
          → Approver reviews the plan: "what will change?"
          → Approver clicks Approve
      → terraform apply runs
```

**Why this matters:** `terraform plan` shows you exactly what will be created, changed, or destroyed. The approval gate gives a human the chance to review that plan before real Azure resources are touched.

---

## YAML Pipeline vs Classic Release Pipeline

| | YAML Pipeline | Classic Release Pipeline |
|-|--------------|--------------------------|
| Stored in | Git repository (as `.yml`) | Azure DevOps database |
| Version controlled | Yes | No |
| Stages | Defined in YAML | Configured in UI |
| Approval Gates | Supported (environment approvals) | Supported (classic gates) |
| **Used in this project** | CI Build stage | CD Release stage (Repo 1) |

---

## This Project's Pattern

```
MCPBootstrap (Repo 0)
  → Build only: init → validate → apply -auto-approve
  → No Release Pipeline (bootstrap infra, low risk)

MCPDevOps (Repo 1)
  → Build Pipeline: init → validate → plan → publish artifact
  → Release Pipeline: [Manual Approval Gate] → terraform apply
```

See: `TDD-B00-003_why_no_release_pipeline.md` for the full architectural decision record.
