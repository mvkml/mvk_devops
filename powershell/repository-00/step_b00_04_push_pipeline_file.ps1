# =============================================================
# STEP B0-4 — Push Pipeline File into MCPBootstrap/pipelines/
# Repository : MCPBootstrap
# Method     : Azure DevOps REST API — POST /git/repositories/{id}/pushes
# File       : azure-pipelines-bootstrap.yml
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT         = "PASTE-YOUR-PAT-HERE"
$org         = "mvishnukiran05"
$repoId      = "669e7823-fd7a-4766-bba8-1e1068d251b0"   # MCPBootstrap repo ID
$localFolder = "c:\git\102_cicd\vs_devops\files-bootstrap"

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Get current branch tip commit ────────────────────
$refUrl    = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/refs?filter=heads/main&api-version=7.0"
$oldCommit = (Invoke-RestMethod -Uri $refUrl -Headers $headers -Method Get).value[0].objectId
Write-Host "Current commit: $oldCommit"

# ── STEP C: Read and Base64 encode pipeline file ──────────────
$pipelineYml = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\azure-pipelines-bootstrap.yml" -Raw)))

# ── STEP D: Build push body ───────────────────────────────────
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step B0-4: Push azure-pipelines-bootstrap.yml into pipelines/ folder"
            changes = @(
                @{
                    changeType = "add"
                    item       = @{ path = "/pipelines/azure-pipelines-bootstrap.yml" }
                    newContent = @{ content = $pipelineYml; contentType = "base64encoded" }
                }
            )
        }
    )
} | ConvertTo-Json -Depth 10

# ── STEP E: Push ──────────────────────────────────────────────
$pushUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/pushes?api-version=7.0"
$response = Invoke-RestMethod -Uri $pushUrl -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS — Pipeline file pushed"
Write-Host "  Push ID   : $($response.pushId)"
Write-Host "  Commit ID : $($response.commits[0].commitId)"
Write-Host "  Author    : $($response.pushedBy.displayName)"

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# SUCCESS — Pipeline file pushed
#   Push ID   : 21
#   Commit ID : acd66cce611daea36c79f2831ce204ab383f4916
#   Author    : vishnu kiran
