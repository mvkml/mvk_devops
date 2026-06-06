# =============================================================
# UTILITY — Check Agent Status in MCP_VISH Pool
# Project : Master Control Program
# Pool    : MCP_VISH (Pool ID: 10)
# Agent   : VIDHYA (Agent ID: 9)
# PAT     : Paste at runtime — never stored in files
# =============================================================

# ── INPUTS ────────────────────────────────────────────────────
$PAT    = "PASTE-YOUR-PAT-HERE"
$org    = "mvishnukiran05"
$poolId = 10   # MCP_VISH

# ── AUTH ──────────────────────────────────────────────────────
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers    = @{
    Authorization  = "Basic $encodedPAT"
    "Content-Type" = "application/json"
}

# ── CHECK 1: Pool exists ───────────────────────────────────────
Write-Host "`n=== Agent Pool: MCP_VISH (ID: $poolId) ===" -ForegroundColor Cyan
$poolUrl  = "https://dev.azure.com/$org/_apis/distributedtask/pools/$poolId`?api-version=7.0"
$pool     = Invoke-RestMethod -Uri $poolUrl -Headers $headers -Method Get
Write-Host "  Pool Name : $($pool.name)"
Write-Host "  Pool Type : $($pool.poolType)"
Write-Host "  Pool Size : $($pool.size) agent(s)"

# ── CHECK 2: All agents in the pool ───────────────────────────
Write-Host "`n=== Agents in MCP_VISH ===" -ForegroundColor Cyan
$agentsUrl = "https://dev.azure.com/$org/_apis/distributedtask/pools/$poolId/agents?includeCapabilities=false&includeLastCompletedRequest=true&api-version=7.0"
$agents    = Invoke-RestMethod -Uri $agentsUrl -Headers $headers -Method Get

if ($agents.count -eq 0) {
    Write-Host "  No agents registered in this pool." -ForegroundColor Yellow
} else {
    foreach ($agent in $agents.value) {
        $statusColor = if ($agent.status -eq "online") { "Green" } else { "Red" }
        Write-Host ""
        Write-Host "  Agent Name    : $($agent.name)" -ForegroundColor $statusColor
        Write-Host "  Agent ID      : $($agent.id)"
        Write-Host "  Status        : $($agent.status)" -ForegroundColor $statusColor
        Write-Host "  Version       : $($agent.version)"
        Write-Host "  OS            : $($agent.osDescription)"
        Write-Host "  Enabled       : $($agent.enabled)"

        if ($agent.lastCompletedRequest) {
            Write-Host "  Last Job      : $($agent.lastCompletedRequest.requestId) — $($agent.lastCompletedRequest.result)"
            Write-Host "  Last Job Time : $($agent.lastCompletedRequest.finishTime)"
        } else {
            Write-Host "  Last Job      : (none)"
        }
    }
}

Write-Host "`n=== Summary ===" -ForegroundColor Cyan
$onlineCount  = ($agents.value | Where-Object { $_.status -eq "online" }).Count
$offlineCount = ($agents.value | Where-Object { $_.status -ne "online" }).Count
Write-Host "  Total Agents   : $($agents.count)"
Write-Host "  Online         : $onlineCount" -ForegroundColor Green
Write-Host "  Offline        : $offlineCount" -ForegroundColor Red

if ($onlineCount -gt 0) {
    Write-Host "`n  Agent is ONLINE — ready to run pipelines." -ForegroundColor Green
    Write-Host "  You can trigger the MCPBootstrap pipeline directly." -ForegroundColor Green
} else {
    Write-Host "`n  Agent is OFFLINE — pipeline will not start until agent is running." -ForegroundColor Red
    Write-Host "  Start the agent: navigate to agent folder → run .\run.cmd" -ForegroundColor Yellow
}
