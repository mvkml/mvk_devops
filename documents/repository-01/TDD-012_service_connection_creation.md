# TDD-012 — Service Connection: azure-sc-terraform
**Version:** 20260604_004147_service_connection_creation  
**Step:** 7 — Create Service Connection  
**Status:** COMPLETED

---

## What Was Done

Created an Azure DevOps Service Connection named `azure-sc-terraform` in the **Master Control Program** project using the REST API (`POST /serviceendpoint/endpoints`).

**Result:**
- Service Connection ID   : `4ed845d8-fd5c-4b3f-b606-2a0a70e6e8f6`
- Service Connection Name : `azure-sc-terraform`
- Type                    : `AzureRM`
- Subscription            : `Azure subscription 1`

---

## Why a Service Connection?

Azure DevOps pipeline tasks (TerraformTaskV4) need to authenticate to Azure when running `terraform init`, `terraform plan`, and `terraform apply`. A Service Connection stores the authentication details securely and allows pipeline YAML to reference it by name — no credentials in the YAML file.

---

## How It Is Used in Pipelines

**azure-pipelines.yml (MCPDevOps):**
```yaml
- task: TerraformTaskV4@4
  inputs:
    provider: 'azurerm'
    command: 'init'
    backendServiceArm: 'azure-sc-terraform'    ← references this service connection
    backendAzureRmResourceGroupName: 'rg-terraform-state'
    backendAzureRmStorageAccountName: 'samcpterraformstate'
    backendAzureRmContainerName: 'tfstate'
    backendAzureRmKey: 'terraform.tfstate'
```

The `backendServiceArm` field tells the Terraform task which service connection to use to authenticate to Azure when connecting to the remote state backend.

---

## Authentication Details

| Field | Value |
|-------|-------|
| Auth Scheme | Service Principal (Manual) |
| Tenant ID | `d4bedd23-f252-4975-8312-b195d1954be3` |
| Client ID | `5e06c8aa-def6-447e-a3dd-3505aea30251` |
| Client Secret | Stored encrypted in Azure DevOps |
| Subscription ID | `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f` |
| Subscription Name | `Azure subscription 1` |
| Scope Level | Subscription |
| Environment | AzureCloud |

---

## How the Subscription Name Was Obtained

To avoid hardcoding the subscription display name, the script:
1. Got an OAuth2 access token from Azure AD using the Service Principal credentials (`client_credentials` grant)
2. Called `GET https://management.azure.com/subscriptions/{id}?api-version=2020-01-01`
3. Extracted `displayName` from the response → `"Azure subscription 1"`

This pattern allows the script to work across subscriptions without knowing the name in advance.

---

## Service Connection vs Variable Group (Recap)

| | Variable Group `terraform-secret-vars` | Service Connection `azure-sc-terraform` |
|-|----------------------------------------|-----------------------------------------|
| Purpose | Inject ARM vars into pipeline env | Authenticate Terraform tasks to Azure |
| Used by | Pipeline `variables:` block | Pipeline task `inputs:` (backendServiceArm) |
| Credentials stored | Encrypted key-value pairs | Encrypted endpoint authorization |

Both are required. Neither contains credentials in the YAML file.

---

## Shared Resource

This service connection is shared between:
- **MCPBootstrap** pipeline — authenticates terraform tasks for bootstrap apply
- **MCPDevOps** pipeline — authenticates terraform tasks for project infra apply

---

## Script Reference

`powershell/repository-01/step_07_create_service_connection.ps1`
