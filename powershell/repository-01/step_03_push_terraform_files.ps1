# =============================================================
# STEP 3 — Push Terraform Files into MCPDevOps/terraform/
# Repository : MCPDevOps
# Method     : Azure DevOps REST API — POST /git/repositories/{id}/pushes
# Files      : main.tf, variables.tf, outputs.tf, terraform.tfvars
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

# ── STEP C: Read and Base64 encode each file ─────────────────
$mainTf      = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\main.tf"          -Raw)))
$variablesTf = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\variables.tf"     -Raw)))
$outputsTf   = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\outputs.tf"       -Raw)))
$tfvars      = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-Content "$localFolder\terraform.tfvars" -Raw)))

# ── STEP D: Build push body ───────────────────────────────────
$body = @{
    refUpdates = @(
        @{ name = "refs/heads/main"; oldObjectId = $oldCommit }
    )
    commits = @(
        @{
            comment = "Step 3: Push Terraform files into terraform/ folder"
            changes = @(
                @{ changeType = "add"; item = @{ path = "/terraform/main.tf"          }; newContent = @{ content = $mainTf;      contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/variables.tf"     }; newContent = @{ content = $variablesTf; contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/outputs.tf"       }; newContent = @{ content = $outputsTf;   contentType = "base64encoded" } },
                @{ changeType = "add"; item = @{ path = "/terraform/terraform.tfvars" }; newContent = @{ content = $tfvars;      contentType = "base64encoded" } }
            )
        }
    )
} | ConvertTo-Json -Depth 10

# ── STEP E: Push ──────────────────────────────────────────────
$pushUrl  = "https://dev.azure.com/$org/_apis/git/repositories/$repoId/pushes?api-version=7.0"
$response = Invoke-RestMethod -Uri $pushUrl -Headers $headers -Method Post -Body $body

Write-Host "SUCCESS — Terraform files pushed"
Write-Host "  Push ID   : $($response.pushId)"
Write-Host "  Commit ID : $($response.commits[0].commitId)"
Write-Host "  Author    : $($response.pushedBy.displayName)"

# ── EXPECTED OUTPUT ───────────────────────────────────────────
# SUCCESS — Terraform files pushed
#   Push ID   : 17
#   Commit ID : 8ec96a150d93aae6e0999394f830e002bf4a4534
#   Author    : vishnu kiran
