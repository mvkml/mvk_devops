# =============================================================
# STEP 1 — Create MCPDevOps Repository in Azure DevOps
# Repository : MCPDevOps
# Method     : Azure DevOps REST API — POST /git/repositories
# Note       : 409 Conflict means repo already exists — not an error
# PAT        : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT       = "PASTE-YOUR-PAT-HERE"
$org       = "mvishnukiran05"
$projectId = "5e20d373-0ff5-4c5b-8d91-6ae97e61aa14"

# ── STEP A: Encode PAT ────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── STEP B: Try to create repository ─────────────────────────
$body = @{
    name    = "MCPDevOps"
    project = @{ id = $projectId }
} | ConvertTo-Json

$url = "https://dev.azure.com/$org/_apis/git/repositories?api-version=7.0"

try {
    $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body
    Write-Host "SUCCESS — Repository Created"
    Write-Host "  Name : $($response.name)"
    Write-Host "  ID   : $($response.id)"
    Write-Host "  URL  : $($response.remoteUrl)"
}
catch {
    if ($_.Exception.Response.StatusCode -eq 409) {
        Write-Host "INFO — Repository already exists (409 Conflict)"

        # Verify by listing all repos
        $listUrl  = "https://dev.azure.com/$org/$projectId/_apis/git/repositories?api-version=7.0"
        $allRepos = Invoke-RestMethod -Uri $listUrl -Headers $headers -Method Get
        $repo     = $allRepos.value | Where-Object { $_.name -eq "MCPDevOps" }

        Write-Host "Verified existing repository:"
        Write-Host "  Name : $($repo.name)"
        Write-Host "  ID   : $($repo.id)"
    } else {
        Write-Host "ERROR: $_"
    }
}

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# INFO — Repository already exists (409 Conflict)
# Verified existing repository:
#   Name : MCPDevOps
#   ID   : a09661d3-99e4-4aff-b832-a79e352f6c36
