# =============================================================
# STEP 2 — Create Folder Structure in MCPDevOps Repository
# Repository : MCPDevOps
# Method     : Azure DevOps REST API — POST /git/repositories/{id}/pushes
# Creates    : terraform/.gitkeep  and  pipelines/.gitkeep
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT    = "PASTE-YOUR-PAT-HERE"
$org    = "mvishnukiran05"
$repoId = "a09661d3-99e4-4aff-b832-a79e352f6c36"   # MCPDevOps repo ID

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Get current branch tip commit ────────────────────
$refUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/refs?filter=heads/main&api-version=7.0"
$refResp = Invoke-RestMethod -Uri $refUrl -Headers $headers -Method Get

if ($refResp.count -eq 0) {
    $oldCommit = "0000000000000000000000000000000000000000"
    Write-Host "Empty repo detected — using zero commit ID"
} else {
    $oldCommit = $refResp.value[0].objectId
    Write-Host "Current commit: $oldCommit"
}

# ── STEP C: Build push body ───────────────────────────────────
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step 2: Create terraform/ and pipelines/ folder structure"
            changes = @(
                @{
                    changeType = "add"
                    item       = @{ path = "/terraform/.gitkeep" }
                    newContent = @{ content = ""; contentType = "rawtext" }
                },
                @{
                    changeType = "add"
                    item       = @{ path = "/pipelines/.gitkeep" }
                    newContent = @{ content = ""; contentType = "rawtext" }
                }
            )
        }
    )
} | ConvertTo-Json -Depth 10

# ── STEP D: Push ──────────────────────────────────────────────
$pushUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/pushes?api-version=7.0"
$response = Invoke-RestMethod -Uri $pushUrl -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS — Folder structure pushed"
Write-Host "  Push ID   : $($response.pushId)"
Write-Host "  Commit ID : $($response.commits[0].commitId)"
Write-Host "  Author    : $($response.pushedBy.displayName)"

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# SUCCESS — Folder structure pushed
#   Push ID   : 16
#   Commit ID : 61f14206cb412c49ca20d664bc7e7da060da82e2
#   Author    : vishnu kiran
