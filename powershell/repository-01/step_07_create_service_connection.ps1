# =============================================================
# STEP 7 — Create Service Connection: azure-sc-terraform
# Project    : Master Control Program
# Method     : Azure DevOps REST API — POST /serviceendpoint/endpoints
# Type       : Azure Resource Manager (Service Principal — Manual)
# PAT        : Paste at runtime — never stored in files
# SECRET     : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT            = "PASTE-YOUR-PAT-HERE"
$org            = "mvishnukiran05"
$projectId      = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$projectName    = "Master Control Program"
$clientId       = "5e06c8aa-def6-447e-a3dd-3505aea30251"
$clientSecret   = "PASTE-ARM-CLIENT-SECRET-HERE"
$tenantId       = "d4bedd23-f252-4975-8312-b195d1954be3"
$subscriptionId = "ce658dab-cae6-43c7-aa43-3f8c2ea7f68f"

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Get subscription name from Azure Management API ──
# Need access token via Service Principal to query subscription display name
$tokenBody = @{
    grant_type    = "client_credentials"
    client_id     = $clientId
    client_secret = $clientSecret
    scope         = "https://management.azure.com/.default"
}
$tokenResp        = Invoke-RestMethod -Uri "https://login.microsoftonline.com/$tenantId/oauth2/v2.0/token" -Method Post -Body $tokenBody
$accessToken      = $tokenResp.access_token
$subInfo          = Invoke-RestMethod -Uri "https://management.azure.com/subscriptions/$subscriptionId`?api-version=2020-01-01" -Headers @{ Authorization = "Bearer $accessToken" }
$subscriptionName = $subInfo.displayName
Write-Host "Subscription Name: $subscriptionName"

# ── STEP C: Build service connection body ─────────────────────
$body = @{
    name = "azure-sc-terraform"
    type = "AzureRM"
    url  = "https://management.azure.com/"
    authorization = @{
        scheme     = "ServicePrincipal"
        parameters = @{
            authenticationType = "spnKey"
            serviceprincipalid = $clientId
            serviceprincipalkey= $clientSecret
            tenantid           = $tenantId
        }
    }
    data = @{
        subscriptionId   = $subscriptionId
        subscriptionName = $subscriptionName
        environment      = "AzureCloud"
        scopeLevel       = "Subscription"
        creationMode     = "Manual"
    }
    serviceEndpointProjectReferences = @(
        @{
            projectReference = @{ id = $projectId; name = $projectName }
            name             = "azure-sc-terraform"
        }
    )
} | ConvertTo-Json -Depth 10

# ── STEP D: Call the API ──────────────────────────────────────
$url      = "https://dev.azure.com/$org/_apis/serviceendpoint/endpoints?api-version=7.0"
$response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS — Service Connection Created"
Write-Host "  ID   : $($response.id)"
Write-Host "  Name : $($response.name)"
Write-Host "  Type : $($response.type)"

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# Subscription Name: <your Azure subscription display name>
# SUCCESS — Service Connection Created
#   ID   : (GUID assigned by Azure DevOps)
#   Name : azure-sc-terraform
#   Type : AzureRM
