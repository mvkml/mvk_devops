# =============================================================
# STEP B0-1 — Create MCPBootstrap Repository in Azure DevOps
# Repository : MCPBootstrap
# Method     : Azure DevOps REST API — POST /git/repositories
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT       = "PASTE-YOUR-PAT-HERE"
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"

# ── STEP A: Encode PAT for Basic Auth header ──────────────────
# Azure DevOps REST API uses HTTP Basic Auth
# Username is blank, password is the PAT
# Format: Base64(":PAT")
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Build request body ────────────────────────────────
# name      = repository name
# project   = which Azure DevOps project to create it in
$body = @{
    name    = "MCPBootstrap"
    project = @{ id = $projectId }
} | ConvertTo-Json

# ── STEP C: Call the API ──────────────────────────────────────
$url = "https://dev.azure.com/$org/_apis/git/repositories?api-version=7.0"

try {
    $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body
    Write-Host "SUCCESS — Repository Created"
    Write-Host "  Name : $($response.name)"
    Write-Host "  ID   : $($response.id)"
    Write-Host "  URL  : $($response.remoteUrl)"
}
catch {
    # 409 Conflict = repository already exists (not an error — just verify it)
    if ($_.Exception.Response.StatusCode -eq 409) {
        Write-Host "INFO — Repository already exists (409 Conflict)"
        Write-Host "Run the verify script to confirm it is there"
    } else {
        Write-Host "ERROR: $_"
    }
}

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# SUCCESS — Repository Created
#   Name : MCPBootstrap
#   ID   : 669e7823-fd7a-4766-bba8-1e1068d251b0
#   URL  : https://mvishnukiran05@dev.azure.com/.../MCPBootstrap
