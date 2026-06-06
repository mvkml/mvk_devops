# =============================================================
# STEP 4 — Push Pipeline File into MCPDevOps/pipelines/
# Repository : MCPDevOps
# Method     : Azure DevOps REST API — POST /git/repositories/{id}/pushes
# File       : azure-pipelines.yml
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT         = "PASTE-YOUR-PAT-HERE"
$org         = "mvishnukiran05"
$repoId      = "a09661d3-99e4-4aff-b832-a79e352f6c36"   # MCPDevOps repo ID
$localFolder = "c:\git\102_cicd\vs_devops\files"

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
$pipelineYml = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\azure-pipelines.yml" -Raw)))

# ── STEP D: Build push body ───────────────────────────────────
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step 4: Push azure-pipelines.yml into pipelines/ folder"
            changes = @(
                @{
                    changeType = "add"
                    item       = @{ path = "/pipelines/azure-pipelines.yml" }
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
#   Push ID   : 18
#   Commit ID : 0715152aa487149738fa5da3cea810c7ca700ac5
#   Author    : vishnu kiran
