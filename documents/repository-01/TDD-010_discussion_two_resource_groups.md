# Technical Design Document — TDD-010
# Discussion Log — Why Two Resource Groups Exist
# Project  : MCPDevOps
# Version  : 20260603_181000_tdd_010_discussion_two_resource_groups
# Author   : Dev DevOps Agent
# Date     : 2026-06-03
# Status   : Active

---

## Purpose

This document logs the discussion that clarified why two resource groups
exist in this project and who is responsible for creating each one.

---

## 1. The Question That Was Asked

> "We are creating two resource groups — one is the official one,
> one is behind the scenes. Is it required to create the Terraform
> resource group explicitly? Who creates it?"

---

## 2. The Two Resource Groups

| # | Resource Group | Purpose | Created By |
|---|---------------|---------|-----------|
| 1 | `rg-terraform-state` | Holds Terraform's state file (behind the scenes) | **Us — manually in Step 5** |
| 2 | `rg-mcp-dev` | The actual project resource group (the goal) | **Terraform — via pipeline in Step 12** |

---

## 3. Why rg-terraform-state Must Be Created Manually

This is called the **Bootstrap Problem**.

Terraform needs a state file to track what it creates.
The state file lives inside the storage account.
The storage account is inside `rg-terraform-state`.
To create `rg-terraform-state`, Terraform needs to run.
To run, Terraform needs a state file.

```
Terraform needs state → state is in storage → storage needs RG
→ RG needs Terraform → Terraform needs state → LOOP — impossible
```

There is no way out of this loop except: someone creates
`rg-terraform-state` manually, once, before Terraform ever runs.

---

## 4. The Analogy — Filing Cabinet

```
You need a filing cabinet to store all your records.
To order the filing cabinet you need to fill out a form.
The form requires a filing cabinet reference number.
You don't have a filing cabinet yet.

Solution: Someone buys the first filing cabinet manually.
After that, you file everything yourself.
```

`rg-terraform-state` is that first filing cabinet.
It is created manually — once — and then Terraform uses it forever.

---

## 5. The User's Conclusion — Confirmed Correct

> "So anyway that has to be created by someone. Is my statement correct?"

**Yes — 100% correct.**

`rg-terraform-state` must be created by someone manually before anything else
can work. It does not matter who — you, a teammate, a script, the Azure Portal.

In this project, **we are that someone**. We create it in Step 5 using `az` CLI.

---

## 6. Two Separate Worlds

```
WORLD 1 — Meta Infrastructure (State Storage)
──────────────────────────────────────────────
rg-terraform-state
  └── samcpterraformstate (Storage Account)
        └── tfstate (Blob Container)
              └── terraform.tfstate (written by Terraform later)

Created by : Us — az CLI — Step 5 — one time only
Managed by : Nobody — never touched again
Rule       : NEVER let Terraform manage its own backend


WORLD 2 — Project Infrastructure (The Goal)
────────────────────────────────────────────
rg-mcp-dev
  └── (future resources as project grows)

Created by : Terraform — via pipeline — Step 12
Managed by : Terraform — can plan, apply, destroy
Rule       : Always goes through the pipeline
```

---

## 7. Enterprise Rule

> The state backend is NEVER managed by the same Terraform
> configuration that uses it.

If Terraform managed `rg-terraform-state` and someone ran `terraform destroy`,
the state backend would be deleted. Terraform would lose memory of everything
it ever created. This is catastrophic in production.

`rg-terraform-state` is intentionally kept outside Terraform's control.

---

## 8. Who Creates What — Full Summary

| Resource | Created By | When | How |
|---------|-----------|------|-----|
| `rg-terraform-state` | Us (manually) | Step 5 | `az group create` |
| `samcpterraformstate` | Us (manually) | Step 5 | `az storage account create` |
| `tfstate` container | Us (manually) | Step 5 | `az storage container create` |
| `terraform.tfstate` | Terraform (automatic) | Step 12 (first apply) | Terraform writes it |
| `rg-mcp-dev` | Terraform (via pipeline) | Step 12 | `terraform apply` |

---

## 9. Related Documents

| Document | Purpose |
|---------|---------|
| TDD-009_why_and_what_storage_account.md | Full pre-execution design for Step 5 |
| TDD-004_repository_and_pipeline_steps.md | Full 13-step plan |

---

## Revision History

| Version | Date | Author | Change |
|---------|------|--------|--------|
| 20260603_181000_tdd_010_discussion_two_resource_groups | 2026-06-03 | Dev DevOps Agent | Initial creation — discussion log |
