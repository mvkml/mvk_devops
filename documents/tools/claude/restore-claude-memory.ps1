# ============================================================
# Claude Memory Restore Agent
# Purpose : Restore Claude memory + conversation transcript
#           to the correct Claude project folder for any
#           given working directory path
# Usage   : .\restore-claude-memory.ps1 -ProjectPath "C:\git\102_cicd\devops"
# ============================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectPath
)

Write-Host "============================================"
Write-Host "CLAUDE MEMORY RESTORE AGENT"
Write-Host "============================================"

# ── STEP 1: Validate backup source ──────────────────────────
$backupDir = $PSScriptRoot
Write-Host ""
Write-Host "---- STEP 1: Validate Backup Source -----------"
Write-Host "Backup location : $backupDir"

$memoryFile    = Join-Path $backupDir "MEMORY.md"
$referenceFile = Join-Path $backupDir "reference_project_ids.md"
$transcripts   = Get-ChildItem -Path $backupDir -Filter "*.jsonl" -ErrorAction SilentlyContinue

$allGood = $true
if (Test-Path $memoryFile)    { Write-Host "  MEMORY.md                : FOUND" }
else                          { Write-Host "  ##[warning] MEMORY.md    : NOT FOUND"; $allGood = $false }

if (Test-Path $referenceFile) { Write-Host "  reference_project_ids.md : FOUND" }
else                          { Write-Host "  ##[warning] reference_project_ids.md : NOT FOUND"; $allGood = $false }

if ($transcripts)             { Write-Host "  Transcript (.jsonl)      : FOUND ($($transcripts.Count) file(s))" }
else                          { Write-Host "  ##[warning] No .jsonl transcript found" }

if (-not $allGood) {
    Write-Host ""
    Write-Host "##[error] Some backup files missing. Restore aborted."
    exit 1
}

# ── STEP 2: Derive Claude project folder name ────────────────
Write-Host ""
Write-Host "---- STEP 2: Derive Claude Project Folder -----"
Write-Host "Project path    : $ProjectPath"

# Convert path to Claude folder name
# e.g. C:\git\102_cicd\devops → c--git-102-cicd-devops
$claudeFolderName = $ProjectPath.ToLower()
$claudeFolderName = $claudeFolderName -replace '^([a-z]):\\', '$1--'   # C:\ → c--
$claudeFolderName = $claudeFolderName -replace '\\', '-'               # \ → -

Write-Host "Claude folder   : $claudeFolderName"

$claudeProjectRoot  = "C:\Users\$env:USERNAME\.claude\projects\$claudeFolderName"
$claudeMemoryDir    = Join-Path $claudeProjectRoot "memory"

Write-Host "Memory path     : $claudeMemoryDir"

# ── STEP 3: Create memory folder ────────────────────────────
Write-Host ""
Write-Host "---- STEP 3: Create Memory Folder -------------"
if (-not (Test-Path $claudeMemoryDir)) {
    New-Item -ItemType Directory -Force -Path $claudeMemoryDir | Out-Null
    Write-Host "  Created : $claudeMemoryDir"
} else {
    Write-Host "  Already exists : $claudeMemoryDir"
}

# ── STEP 4: Restore memory files ────────────────────────────
Write-Host ""
Write-Host "---- STEP 4: Restore Memory Files -------------"
Copy-Item -Path $memoryFile    -Destination $claudeMemoryDir -Force
Write-Host "  Restored : MEMORY.md"

Copy-Item -Path $referenceFile -Destination $claudeMemoryDir -Force
Write-Host "  Restored : reference_project_ids.md"

# ── STEP 5: Restore transcript ──────────────────────────────
Write-Host ""
Write-Host "---- STEP 5: Restore Conversation Transcript --"
if ($transcripts) {
    foreach ($t in $transcripts) {
        Copy-Item -Path $t.FullName -Destination $claudeProjectRoot -Force
        Write-Host "  Restored : $($t.Name) ($([math]::Round($t.Length/1MB, 1)) MB)"
    }
} else {
    Write-Host "  No transcript to restore (skipped)"
}

# ── STEP 6: Verify restore ──────────────────────────────────
Write-Host ""
Write-Host "---- STEP 6: Verify Restore -------------------"
Write-Host "Claude project root contents:"
Get-ChildItem -Path $claudeProjectRoot -Recurse |
    Select-Object FullName, Length |
    Format-Table -AutoSize

# ── DONE ────────────────────────────────────────────────────
Write-Host "============================================"
Write-Host "RESTORE COMPLETE"
Write-Host "--------------------------------------------"
Write-Host "Project path    : $ProjectPath"
Write-Host "Memory restored : $claudeMemoryDir"
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Open Claude Code in: $ProjectPath"
Write-Host "  2. Claude will automatically load memory from restored location"
Write-Host "  3. All project context, IDs, and feedback will be available"
Write-Host "============================================"
