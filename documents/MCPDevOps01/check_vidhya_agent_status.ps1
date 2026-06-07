# -----------------------------------------------
# Script  : check_vidhya_agent_status.ps1
# Project : MCPDevOps01
# Purpose : Check if VIDHYA agent is online/enabled in MCP_VISH pool
# Usage   : .\check_vidhya_agent_status.ps1 -Pat "your-pat-here"
# -----------------------------------------------

param(
    [Parameter(Mandatory = $true)]
    [string]$Pat
)

$org     = "mvishnukiran05"
$pool    = "MCP_VISH"
$headers = @{
    Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$Pat"))
}

Write-Host "============================================"
Write-Host " VIDHYA Agent Status Check"
Write-Host "============================================"

# Step 1: Get pool ID
Write-Host "`n---- Step 1: Finding pool '$pool' --------"

try {
    $url = "https://dev.azure.com/$org/_apis/distributedtask/pools?api-version=7.1"
    Write-Host "  Calling API: $url"
    $pools = Invoke-RestMethod $url -Headers $headers -ErrorAction Stop
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    Write-Host "  ERROR: API call failed." -ForegroundColor Red
    Write-Host "  HTTP Status : $statusCode" -ForegroundColor Red
    Write-Host "  Detail      : $($_.Exception.Message)" -ForegroundColor Red
    if ($statusCode -eq 401) {
        Write-Host "`n  >> PAT is invalid or expired. Generate a new PAT with 'Agent Pools (Read)' scope." -ForegroundColor Yellow
    } elseif ($statusCode -eq 403) {
        Write-Host "`n  >> PAT does not have permission. Ensure 'Agent Pools (Read)' scope is granted." -ForegroundColor Yellow
    }
    exit 1
}

$poolObj = $pools.value | Where-Object { $_.name -eq $pool }

if (-not $poolObj) {
    Write-Host "  Pool '$pool' not found. Available pools:" -ForegroundColor Yellow
    $pools.value | ForEach-Object { Write-Host "    - $($_.name)" }
    exit 1
}

Write-Host "  Pool ID : $($poolObj.id)"
Write-Host "  Pool    : $($poolObj.name)"

# Step 2: Get agents in pool
Write-Host "`n---- Step 2: Checking agents -------------"

try {
    $url = "https://dev.azure.com/$org/_apis/distributedtask/pools/$($poolObj.id)/agents?includeCapabilities=false&api-version=7.1"
    Write-Host "  Calling API: $url"
    $agents = Invoke-RestMethod $url  -Headers $headers -ErrorAction Stop
} catch {
    Write-Host "  ERROR: Failed to get agents. $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

if ($agents.count -eq 0) {
    Write-Host "  No agents found in pool '$pool'." -ForegroundColor Yellow
    exit 0
}

foreach ($agent in $agents.value) {
    $statusColor = if ($agent.status -eq "online") { "Green" } else { "Red" }
    Write-Host "`n  Agent   : $($agent.name)"
    Write-Host "  Status  : $($agent.status)" -ForegroundColor $statusColor
    Write-Host "  Enabled : $($agent.enabled)"
    Write-Host "  Version : $($agent.version)"
}

Write-Host "`n============================================"
