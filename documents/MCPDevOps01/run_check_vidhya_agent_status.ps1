# -----------------------------------------------
# Script  : run_check_vidhya_agent_status.ps1
# Project : MCPDevOps01
# Purpose : Runner — executes check_vidhya_agent_status.ps1
# -----------------------------------------------

param(
    [Parameter(Mandatory = $true)]
    [string]$Pat
)

$script = "C:\git\102_cicd\devops\documents\MCPDevOps01\check_vidhya_agent_status.ps1"

& $script -Pat $Pat
