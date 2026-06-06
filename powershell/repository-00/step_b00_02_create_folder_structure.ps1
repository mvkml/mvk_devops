# =============================================================
# STEP B0-2 — Create Folder Structure in MCPBootstrap Repo
# Repository : MCPBootstrap
# Method     : Azure DevOps REST API — POST /git/repositories/{id}/pushes
# Creates    : terraform/.gitkeep  and  pipelines/.gitkeep
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT    = "PASTE-YOUR-PAT-HERE"
$org    = "mvishnukiran05"
$repoId = "669e7823-fd7a-4766-bba8-1e1068d251b0"   # MCPBootstrap repo ID

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Get current branch tip commit ────────────────────
# oldObjectId tells Azure DevOps what the current latest commit is
# For a brand new empty repo with NO commits → use 40 zeros
# For a repo that already has commits → fetch the real commit ID
$refUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/refs?filter=heads/main&api-version=7.0"
$refResp = Invoke-RestMethod -Uri $refUrl -Headers $headers -Method Get

if ($refResp.count -eq 0) {
    # Empty repo — no commits yet
    $oldCommit = "0000000000000000000000000000000000000000"
    Write-Host "Empty repo detected — using zero commit ID"
} else {
    $oldCommit = $refResp.value[0].objectId
    Write-Host "Current commit: $oldCommit"
}

# ── STEP C: Build push body ───────────────────────────────────
# Git cannot track empty folders — .gitkeep is a placeholder file
# contentType "rawtext" with empty content creates an empty file
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step B0-2: Create terraform/ and pipelines/ folder structure"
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
#   Push ID   : 19
#   Commit ID : 5b75dd4d4e810d3783ab28dda92654143e475bb4
#   Author    : vishnu kiran
