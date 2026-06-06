# Topic: Service Connection — Azure Resource Manager
**Category:** Azure DevOps / Azure Authentication  
**Encountered in:** Step 7 (upcoming) — Create `azure-sc-terraform`

---

## What is a Service Connection?

A **Service Connection** is a stored, trusted link between an Azure DevOps project and an external service (like Azure). It allows pipeline tasks to authenticate to Azure without embedding credentials in the pipeline YAML.

Think of it as a saved login that pipeline tasks use automatically.

---

## Why Do Pipelines Need a Service Connection?

Azure DevOps pipeline tasks (like `TerraformTaskV4`) need to:
- Connect to Azure to run `terraform init`, `terraform plan`, `terraform apply`
- Authenticate using the Service Principal credentials

Without a service connection, the task has no way to know which Azure subscription to use or how to authenticate.

In `azure-pipelines.yml`:
```yaml
- task: TerraformTaskV4@4
  inputs:
    provider: 'azurerm'
    command: 'init'
    backendServiceArm: 'azure-sc-terraform'   ← service connection name
```

---

## Service Connection vs Variable Group

| | Variable Group | Service Connection |
|-|---------------|-------------------|
| What it stores | Key-value pairs (strings, secrets) | Azure authentication configuration |
| Who uses it | Pipeline YAML variables block | Pipeline task `inputs` (azureSubscription, backendServiceArm) |
| Authentication | Values injected as env vars | Azure DevOps manages the OAuth token exchange |
| Created via | REST: `/distributedtask/variablegroups` | REST: `/serviceendpoint/endpoints` |

**Both are needed.** Variable Group stores the ARM variables for Terraform CLI. Service Connection stores the authentication for Terraform pipeline tasks.

---

## Types of Service Connections

| Type | Description |
|------|-------------|
| Azure Resource Manager (Service Principal) | Uses a pre-created Service Principal — **this project** |
| Azure Resource Manager (Managed Identity) | Uses a managed identity (agent must be in Azure) |
| Azure Resource Manager (Workload Federation) | Modern OIDC-based — no secret needed |
| GitHub, Docker Registry, etc. | Other external services |

This project uses **Service Principal** type — the same Service Principal whose credentials are stored in the variable group.

---

## What Gets Created (Step 7)

| Field | Value |
|-------|-------|
| Name | `azure-sc-terraform` |
| Type | Azure Resource Manager |
| Auth scheme | Service Principal (manual) |
| Subscription ID | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |
| Tenant ID | `d4bedd23-f252-4975-8312-b195d1954be3` |
| Client ID | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| Client Secret | (from ARM_CLIENT_SECRET — stored securely) |

---

## REST API Pattern (Step 7)

```
POST https://dev.azure.com/{org}/{project}/_apis/serviceendpoint/endpoints?api-version=7.0
```

The body includes the endpoint type, authorization scheme, and ARM credentials. Azure DevOps stores the credentials encrypted and returns an endpoint ID used to reference the connection in pipeline YAML.

See: `powershell/repository-01/step_07_create_service_connection.ps1` (to be created in Step 7)
