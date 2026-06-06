# =============================================================
# STEP B0-8 — Run MCPBootstrap-CI Pipeline
# Project    : Master Control Program
# Method     : Azure DevOps REST API — POST /build/builds
# Pipeline   : MCPBootstrap-CI (Definition ID: 5)
# Result     : Creates rg-terraform-state + samcpterraformstate in Azure
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT              = "PASTE-YOUR-PAT-HERE"
$org              = "mvishnukiran05"
$projectId        = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"
$pipelineId       = 5   # MCPBootstrap-CI

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Queue the build run ───────────────────────────────
$body = @{
    definition   = @{ id = $pipelineId }
    sourceBranch = "refs/heads/main"
} | ConvertTo-Json

$queueUrl = "https://dev.azure.com/$org/$projectId/_apis/build/builds?api-version=7.0"
$build    = Invoke-RestMethod -Uri $queueUrl -Headers $headers -Method Post -Body $body

$buildId  = $build.id
$buildUrl = $build._links.web.href
Write-Host "Build queued — ID: $buildId"
Write-Host "Track at: $buildUrl"

# ── STEP C: Poll until build completes ────────────────────────
Write-Host "Waiting for pipeline to complete..."
do {
    Start-Sleep -Seconds 15
    $statusUrl    = "https://dev.azure.com/$org/$projectId/_apis/build/builds/$buildId`?api-version=7.0"
    $buildStatus  = Invoke-RestMethod -Uri $statusUrl -Headers $headers -Method Get
    $status       = $buildStatus.status
    $result       = $buildStatus.result
    Write-Host "  Status: $status | Result: $result"
} while ($status -ne "completed")

Write-Host ""
if ($result -eq "succeeded") {
    Write-Host "SUCCESS — Pipeline completed"
    Write-Host "  Build ID : $buildId"
    Write-Host "  Result   : $result"
    Write-Host "  Azure resources created:"
    Write-Host "    - rg-terraform-state (Resource Group)"
    Write-Host "    - samcpterraformstate (Storage Account)"
    Write-Host "    - tfstate (Blob Container)"
} else {
    Write-Host "FAILED — Pipeline result: $result"
    Write-Host "  Check logs at: $buildUrl"
}

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# Build queued — ID: (assigned by Azure DevOps)
# Track at: https://dev.azure.com/mvishnukiran05/...
# Waiting for pipeline to complete...
#   Status: inProgress | Result:
#   Status: completed  | Result: succeeded
# SUCCESS — Pipeline completed
#   Build ID : (id)
#   Result   : succeeded
#   Azure resources created:
#     - rg-terraform-state (Resource Group)
#     - samcpterraformstate (Storage Account)
#     - tfstate (Blob Container)
