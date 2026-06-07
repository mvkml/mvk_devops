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
$pools   = Invoke-RestMethod "https://dev.azure.com/$org/_apis/distributedtask/pools?api-version=7.1" -Headers $headers
$poolObj = $pools.value | Where-Object { $_.name -eq $pool }

if (-not $poolObj) {
    Write-Host "  ERROR: Pool '$pool' not found." -ForegroundColor Red
    exit 1
}
Write-Host "  Pool ID : $($poolObj.id)"
Write-Host "  Pool    : $($poolObj.name)"

# Step 2: Get agents in pool
Write-Host "`n---- Step 2: Checking agents -------------"
$agents = Invoke-RestMethod "https://dev.azure.com/$org/_apis/distributedtask/pools/$($poolObj.id)/agents?includeCapabilities=false&api-version=7.1" -Headers $headers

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
