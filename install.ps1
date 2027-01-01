# Links the VCNR skills into a Claude Code config folder on Windows (personal skills for every project).
# Usage (PowerShell, no admin needed):
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -ConfigDir "$env:USERPROFILE\.claude-account2"
# Updates: git pull is enough, the junctions follow the repo. Re-run only when new skills are added.

param(
  [string[]]$ConfigDir = @()
)
$ErrorActionPreference = 'Stop'

$Repo  = Split-Path -Parent $MyInvocation.MyCommand.Path
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if ($ConfigDir.Count -eq 0) {
  if ($env:CLAUDE_CONFIG_DIR) { $ConfigDir = @($env:CLAUDE_CONFIG_DIR) }
  else { $ConfigDir = @(Join-Path $env:USERPROFILE '.claude') }
}

foreach ($dir in $ConfigDir) {
  Write-Host "Installing into $dir"
  $skillsDir = Join-Path $dir 'skills'
  # backups go outside skills\, or Claude would load them as duplicate skills
  $backupDir = Join-Path $dir ".vcnr-skills-backup-$Stamp"
  New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null

  Get-ChildItem -Directory (Join-Path $Repo 'skills') | ForEach-Object {
    $dst = Join-Path $skillsDir $_.Name
    $item = Get-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue
    if ($item) {
      if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        $item.Delete()   # an old junction or symlink: remove the link only, never the target
      } else {
        New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
        Move-Item -LiteralPath $dst -Destination $backupDir
        Write-Host "  backed up $dst -> $backupDir"
      }
    }
    # directory junctions work without admin rights or Developer Mode
    New-Item -ItemType Junction -Path $dst -Target $_.FullName | Out-Null
    Write-Host "  linked $dst"
  }
}
Write-Host "Done. Start a new Claude Code session to load the skills."
