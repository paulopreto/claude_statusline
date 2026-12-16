# claude_statusline installer for Windows PowerShell 5.1+ / PowerShell 7.
#   irm https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.ps1 | iex
# With options:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.ps1))) -Project
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/paulopreto/claude_statusline/main/install.ps1))) -Uninstall
# Env: SL_REF (branch/tag, default main), SL_BASE_URL (override download base).
# The statusline itself is a bash script: Claude Code on Windows runs it through Git Bash. It needs jq.
param([switch]$Project, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$Repo = 'paulopreto/claude_statusline'
$Ref  = if ($env:SL_REF) { $env:SL_REF } else { 'main' }
$Base = if ($env:SL_BASE_URL) { $env:SL_BASE_URL } else { "https://raw.githubusercontent.com/$Repo/$Ref" }
$ClaudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$ScriptDst = Join-Path $ClaudeDir 'statusline.sh'
$Settings  = if ($Project) { Join-Path (Get-Location) '.claude/settings.json' } else { Join-Path $ClaudeDir 'settings.json' }
$Stamp = Get-Date -Format 'yyyyMMddHHmmss'

function Say($m) { Write-Host "==> $m" }

if ($Uninstall) {
  if (Test-Path $Settings) {
    Copy-Item $Settings "$Settings.bak-uninstall-$Stamp"
    $j = Get-Content $Settings -Raw | ConvertFrom-Json
    $j.PSObject.Properties.Remove('statusLine')
    $j | ConvertTo-Json -Depth 20 | Set-Content -Encoding UTF8 $Settings
    Say "removed statusLine from $Settings"
  }
  if (Test-Path $ScriptDst) { Remove-Item $ScriptDst -Force; Say "removed $ScriptDst" }
  return
}

if (-not (Get-Command jq -ErrorAction SilentlyContinue)) {
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    Say 'jq not found, installing with winget'
    winget install -e --id jqlang.jq --accept-source-agreements --accept-package-agreements
  } else {
    Write-Warning 'jq not found (the statusline needs it). Install jq and reopen the terminal.'
  }
}
if (-not (Get-Command bash -ErrorAction SilentlyContinue)) {
  Write-Warning 'bash not found. Install Git for Windows (Git Bash) so Claude Code can run the statusline.'
}

New-Item -ItemType Directory -Force -Path $ClaudeDir, (Split-Path $Settings) | Out-Null
if (Test-Path $ScriptDst) { Copy-Item $ScriptDst "$ScriptDst.bak-$Stamp"; Say "backup: $ScriptDst.bak-$Stamp" }
Say "downloading statusline.sh from $Base"
$text = (Invoke-RestMethod "$Base/statusline.sh") -replace "`r`n", "`n"
if (-not $text.StartsWith('#!')) { throw 'downloaded file does not look like a script' }
[System.IO.File]::WriteAllText($ScriptDst, $text, (New-Object System.Text.UTF8Encoding($false)))

if (Test-Path $Settings) {
  Copy-Item $Settings "$Settings.bak-$Stamp"
  $j = Get-Content $Settings -Raw | ConvertFrom-Json
} else { $j = [pscustomobject]@{} }
$cmd = 'bash "' + ($ScriptDst -replace '\\', '/') + '"'
$sl = [pscustomobject]@{ type = 'command'; command = $cmd; refreshInterval = 2 }
if ($j.PSObject.Properties['statusLine']) { $j.statusLine = $sl } else { $j | Add-Member -NotePropertyName statusLine -NotePropertyValue $sl }
$j | ConvertTo-Json -Depth 20 | Set-Content -Encoding UTF8 $Settings

Say "installed: $ScriptDst"
Say "settings:  $Settings"
Say 'Send a message in Claude Code (or run /compact) to see the panel.'
