# install.ps1 - Synchronise la config Claude Desktop via OneDrive
# Exécuter en tant qu'administrateur (nécessaire pour les symlinks)

param(
    [string]$OneDrivePath = "$env:USERPROFILE\OneDrive - Guestify"
)

$ErrorActionPreference = "Stop"

# Chemins
$claudeConfigDir = "$env:APPDATA\Claude"
$claudeConfigFile = "$claudeConfigDir\claude_desktop_config.json"
$oneDriveSyncDir = "$OneDrivePath\Claude-Sync"
$oneDriveSyncFile = "$oneDriveSyncDir\claude_desktop_config.json"
$repoConfigFile = Join-Path $PSScriptRoot "claude_desktop_config.json"

Write-Host "=== Claude Desktop Config Sync ===" -ForegroundColor Cyan
Write-Host ""

# 1. Créer le dossier de sync dans OneDrive s'il n'existe pas
if (-not (Test-Path $oneDriveSyncDir)) {
    Write-Host "Creation du dossier de sync OneDrive: $oneDriveSyncDir"
    New-Item -ItemType Directory -Path $oneDriveSyncDir -Force | Out-Null
}

# 2. Copier la config du repo vers OneDrive (si première installation ou mise à jour)
if (-not (Test-Path $oneDriveSyncFile)) {
    Write-Host "Copie de la config du repo vers OneDrive..."
    Copy-Item $repoConfigFile $oneDriveSyncFile
} else {
    Write-Host "Config deja presente dans OneDrive."
    $repoHash = (Get-FileHash $repoConfigFile).Hash
    $oneDriveHash = (Get-FileHash $oneDriveSyncFile).Hash
    if ($repoHash -ne $oneDriveHash) {
        Write-Host "La config du repo est differente de celle dans OneDrive." -ForegroundColor Yellow
        $choice = Read-Host "Ecraser la config OneDrive avec celle du repo? (o/n)"
        if ($choice -eq "o") {
            Copy-Item $repoConfigFile $oneDriveSyncFile -Force
            Write-Host "Config OneDrive mise a jour." -ForegroundColor Green
        }
    }
}

# 3. Créer le symlink depuis le dossier Claude vers OneDrive
if (Test-Path $claudeConfigFile) {
    $item = Get-Item $claudeConfigFile -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Write-Host "Symlink deja en place: $claudeConfigFile -> $oneDriveSyncFile" -ForegroundColor Green
        exit 0
    } else {
        # Backup de l'ancienne config
        $backupFile = "$claudeConfigFile.backup.$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Write-Host "Backup de la config existante: $backupFile"
        Move-Item $claudeConfigFile $backupFile
    }
}

# Créer le dossier Claude s'il n'existe pas
if (-not (Test-Path $claudeConfigDir)) {
    New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null
}

# Créer le symlink
Write-Host "Creation du symlink..."
Write-Host "  $claudeConfigFile -> $oneDriveSyncFile"
New-Item -ItemType SymbolicLink -Path $claudeConfigFile -Target $oneDriveSyncFile | Out-Null

Write-Host ""
Write-Host "Termine! La config Claude est maintenant synchronisee via OneDrive." -ForegroundColor Green
Write-Host "Toute modification sera automatiquement partagee entre tes machines." -ForegroundColor Green
