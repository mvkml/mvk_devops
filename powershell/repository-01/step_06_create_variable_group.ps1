# =============================================================
# STEP 6 — Create Variable Group: terraform-secret-vars
# Project    : Master Control Program
# Method     : Azure DevOps REST API — POST /distributedtask/variablegroups
# Contains   : 4 ARM variables (CLIENT_SECRET stored as secret)
# PAT        : Paste at runtime — never stored in files
# SECRET     : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT          = "PASTE-YOUR-PAT-HERE"
$org          = "mvishnukiran05"
$projectId    = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$clientSecret = "PASTE-ARM-CLIENT-SECRET-HERE"   # Never store the real value

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Build variable group body ────────────────────────
# isSecret = true  → value is encrypted in Azure DevOps, never shown in UI again
# isSecret = false → value visible in UI (safe for non-sensitive IDs)
$body = @{
    name        = "terraform-secret-vars"
    type        = "Vsts"
    description = "ARM credentials for Terraform — MasterControlProgram project"
    variables   = @{
        ARM_CLIENT_ID       = @{ value = "5e06c8aa-def6-447e-a3dd-3505aea30251"; isSecret = $false }
        ARM_CLIENT_SECRET   = @{ value = $clientSecret;                           isSecret = $true  }
        ARM_TENANT_ID       = @{ value = "d4bedd23-f252-4975-8312-b195d1954be3"; isSecret = $false }
        ARM_SUBSCRIPTION_ID = @{ value = "ce658dab-cae6-43c7-aa43-3f8c2ea7f68f"; isSecret = $false }
    }
    variableGroupProjectReferences = @(
        @{
            projectReference = @{ id = $projectId; name = "Master Control Program" }
            name             = "terraform-secret-vars"
        }
    )
} | ConvertTo-Json -Depth 10

# ── STEP C: Call the API ──────────────────────────────────────
$url = "https://dev.azure.com/$org/_apis/distributedtask/variablegroups?api-version=7.0"

$response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS — Variable Group Created"
Write-Host "  ID   : $($response.id)"
Write-Host "  Name : $($response.name)"
Write-Host "  Type : $($response.type)"

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# SUCCESS — Variable Group Created
#   ID   : (assigned by Azure DevOps)
#   Name : terraform-secret-vars
#   Type : Vsts
