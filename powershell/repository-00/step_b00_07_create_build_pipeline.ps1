# =============================================================
# STEP B0-7 — Create Build Pipeline for MCPBootstrap
# Project    : Master Control Program
# Method     : Azure DevOps REST API — POST /build/definitions
# Repository : MCPBootstrap
# YAML file  : pipelines/azure-pipelines-bootstrap.yml
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT       = "PASTE-YOUR-PAT-HERE"
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$repoId    = "669e7823-fd7a-4766-bba8-1e1068d251b0"   # MCPBootstrap repo ID

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Set agent queue ───────────────────────────────────
# Queue ID 8 = "Hosted Ubuntu 1604" — project-scoped queue used as the definition default.
# The actual agent is resolved at runtime from the YAML pool block (vmImage: ubuntu-latest),
# so this value is just a placeholder the API requires.
$queueId = 8

# ── STEP C: Build pipeline definition body ────────────────────
# process.type = 2  → YAML pipeline (not classic designer)
# quality = 1       → real definition (not draft)
$body = @{
    name    = "MCPBootstrap-CI"
    quality = 1
    queue   = @{ id = $queueId }
    process = @{
        type             = 2
        yamlFilename     = "pipelines/azure-pipelines-bootstrap.yml"
    }
    repository = @{
        id            = $repoId
        type          = "TfsGit"
        name          = "MCPBootstrap"
        defaultBranch = "refs/heads/main"
    }
    project = @{ id = $projectId }
} | ConvertTo-Json -Depth 10

# ── STEP D: Call the API ──────────────────────────────────────
$url = "https://dev.azure.com/$org/$projectId/_apis/build/definitions?api-version=7.0"

try {
    $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body
    Write-Host "SUCCESS — Build Pipeline Created"
    Write-Host "  ID         : $($response.id)"
    Write-Host "  Name       : $($response.name)"
    Write-Host "  YAML File  : $($response.process.yamlFilename)"
    Write-Host "  Repository : $($response.repository.name)"
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    $errorBody  = $_.ErrorDetails.Message
    Write-Host "ERROR ($statusCode): $errorBody"
}

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# Agent Pool: Azure Pipelines (ID: <id>)
# SUCCESS — Build Pipeline Created
#   ID         : (assigned by Azure DevOps)
#   Name       : MCPBootstrap-CI
#   YAML File  : pipelines/azure-pipelines-bootstrap.yml
#   Repository : MCPBootstrap
