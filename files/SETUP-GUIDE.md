# ================================================================
# SETUP GUIDE — Azure DevOps CI/CD for Terraform
# Project : Master Control Program (MCPDevOps)
# Org     : https://dev.azure.com/mvishnukiran05
# ================================================================

## OVERVIEW
This guide walks you through:
1. Creating Storage Account for Terraform State (one-time)
2. Setting up Service Connection in Azure DevOps
3. Creating Pipeline Secret Variables
4. Pushing Terraform files to Azure Repo
5. Creating the Build Pipeline (CI)
6. Creating the Release Pipeline (CD) with Manual Approval

---

## STEP 1 — Create Storage Account for Terraform State
(Run this once in Azure Cloud Shell or locally)

```bash
# Login
az login

# Set subscription
az account set --subscription "ce658dab-cae6-43c7-aa43-3f8c2ea7f68f"

# Create resource group for state storage
az group create \
  --name rg-terraform-state \
  --location "Central India"

# Create storage account (must be globally unique, lowercase, 3-24 chars)
az storage account create \
  --name samcpterraformstate \
  --resource-group rg-terraform-state \
  --location "Central India" \
  --sku Standard_LRS

# Create blob container
az storage container create \
  --name tfstate \
  --account-name samcpterraformstate
```

---

## STEP 2 — Create Service Connection in Azure DevOps

1. Go to: https://dev.azure.com/mvishnukiran05/Master%20Control%20Program
2. Click: Project Settings (bottom-left gear icon)
3. Click: Service Connections → New Service Connection
4. Select: Azure Resource Manager → Next
5. Select: Service Principal (Manual) → Next
6. Fill in:
   - Subscription ID : ce658dab-cae6-43c7-aa43-3f8c2ea7f68f
   - Subscription Name: (your subscription name)
   - Service Principal ID (Client ID): 5e06c8aa-def6-447e-a3dd-3505aea30251
   - Service Principal Key (Secret): [your client secret]
   - Tenant ID: d4bedd23-f252-4975-8312-b195d1954be3
7. Service Connection Name: azure-sc-terraform
8. Check: Grant access permission to all pipelines
9. Click: Verify and Save

---

## STEP 3 — Create Variable Group with Secret Variables

1. Go to: Pipelines → Library → + Variable Group
2. Name the group: terraform-secret-vars
3. Add these variables (click the lock icon to make them secret):

   | Variable Name       | Value                                    | Secret |
   |---------------------|------------------------------------------|--------|
   | ARM_CLIENT_ID       | 5e06c8aa-def6-447e-a3dd-3505aea30251    | YES    |
   | ARM_CLIENT_SECRET   | [your client secret]                     | YES    |
   | ARM_TENANT_ID       | d4bedd23-f252-4975-8312-b195d1954be3    | YES    |
   | ARM_SUBSCRIPTION_ID | ce658dab-cae6-43c7-aa43-3f8c2ea7f68f   | YES    |

4. Click: Save

---

## STEP 4 — Push Terraform Files to Azure Repo

```bash
# Clone your Azure Repo
git clone https://dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps
cd MCPDevOps

# Copy the terraform folder from this package
# Your repo structure should look like:
# MCPDevOps/
# ├── terraform/
# │   ├── main.tf
# │   ├── variables.tf
# │   ├── outputs.tf
# │   └── terraform.tfvars
# └── pipelines/
#     └── azure-pipelines.yml

# Push to main branch
git add .
git commit -m "feat: Add Terraform files and Azure DevOps pipeline"
git push origin main
```

---

## STEP 5 — Create Build Pipeline (CI)

1. Go to: Pipelines → Pipelines → New Pipeline
2. Select: Azure Repos Git
3. Select repo: MCPDevOps
4. Select: Existing Azure Pipelines YAML file
5. Branch: main
6. Path: /pipelines/azure-pipelines.yml
7. Click: Continue → Run

The Build Pipeline will:
- Install Terraform 1.7.5
- Run terraform init (connects to remote state)
- Run terraform validate
- Run terraform plan (generates tfplan file)
- Publish the plan as a build artifact

---

## STEP 6 — Create Release Pipeline (CD) with Manual Approval

1. Go to: Pipelines → Releases → New Pipeline
2. Select template: Empty Job
3. Name the Stage: Dev

### Add Artifact:
4. Click: + Add Artifact
5. Source type: Build
6. Project: Master Control Program
7. Source (Build pipeline): [select your build pipeline]
8. Default version: Latest
9. Click: Add

### Add Manual Approval Gate:
10. Click the lightning bolt icon (Pre-deployment conditions) on the Dev stage
11. Enable: Pre-deployment approvals
12. Add Approvers: [your email / team]
13. Timeout: 7 days (or your preference)

### Add Terraform Apply Task:
14. Click Tasks → Dev → Agent Job → + Add Task
15. Search and add: Terraform Tool Installer
    - Version: 1.7.5
16. Add Task: Terraform (by Microsoft DevLabs)
    - Display Name: Terraform Init
    - Command: init
    - Configuration directory: $(System.ArtifactsDirectory)/terraform-plan/terraform
    - AzureRM Backend Configuration: azure-sc-terraform
    - Resource Group: rg-terraform-state
    - Storage Account: samcpterraformstate
    - Container: tfstate
    - Key: terraform.tfstate

17. Add another Terraform Task:
    - Display Name: Terraform Apply
    - Command: apply
    - Configuration directory: $(System.ArtifactsDirectory)/terraform-plan/terraform
    - Additional Arguments: -auto-approve tfplan
    - Azure Subscription: azure-sc-terraform

### Add Pipeline Variables in Release:
18. Click Variables tab
19. Add the same 4 secret variables from Step 3
    (ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID)
    - Mark all as Secret

20. Click: Save → Create Release

---

## STEP 7 — Verify Resource Group Created

After the release pipeline runs successfully:

1. Go to: https://portal.azure.com
2. Navigate to: Resource Groups
3. You should see: rg-mcp-dev (location: Central India)

Or via CLI:
```bash
az group show --name rg-mcp-dev
```

---

## FILE REFERENCE

| File | Purpose |
|------|---------|
| terraform/main.tf | Provider config + Resource Group resource |
| terraform/variables.tf | All input variable definitions |
| terraform/outputs.tf | Output values after apply |
| terraform/terraform.tfvars | Non-sensitive default values |
| pipelines/azure-pipelines.yml | Build Pipeline (CI) YAML |
| pipelines/release-pipeline-reference.yml | Release Pipeline reference (CD) |

---

## IMPORTANT SECURITY NOTES

1. NEVER commit client_secret to Git
2. Always store secrets in Azure DevOps Variable Groups (marked as Secret)
3. Regenerate your client_secret if it was exposed
4. Use Azure Key Vault integration for production environments

---

## TROUBLESHOOTING

| Error | Fix |
|-------|-----|
| Backend init fails | Ensure storage account exists and SP has Storage Blob Data Contributor role |
| Service connection verify fails | Check Client ID, Secret, Tenant ID are correct |
| Terraform plan fails | Check SP has Contributor role on subscription |
| Pipeline can't find variable group | Link variable group to pipeline in Library settings |
