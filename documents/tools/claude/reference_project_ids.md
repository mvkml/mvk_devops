---
name: reference-project-ids
description: All non-sensitive Azure DevOps and Azure resource IDs for the MCPDevOps project — read this at the start of every session to avoid asking the user for IDs they've already provided
metadata:
  type: reference
---

Reference file location: `c:\git\102_cicd\vs_devops\agile\reference\project_ids.md`

## Key IDs (non-sensitive — safe to read from file)

- Org: `mvishnukiran05`
- Project ID: `5e20d373-0ff5-4c5b-8d91-6ae97e61aa14`
- MCPDevOps Repo ID: `a09661d3-99e4-4aff-b832-a79e352f6c36`
- ARM_CLIENT_ID: `5e06c8aa-def6-447e-a3dd-3505aea30251`
- ARM_TENANT_ID: `d4bedd23-f252-4975-8312-b195d1954be3`
- ARM_SUBSCRIPTION_ID: `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f`
- MCPBootstrap Repo ID: (fill after creation)

## Runtime secrets — ALWAYS ask the user, NEVER store in files

- PAT → Azure DevOps REST API calls
- ARM_CLIENT_SECRET → Terraform/az CLI authentication

**Why:** PAT is a password that rotates. CLIENT_SECRET gives full Azure access. Both are security boundaries.
