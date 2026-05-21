# install.ps1 - Synchronise la config MCP de Claude Desktop via OneDrive
#
# Supporte:
#  - Claude Desktop (Microsoft Store / UWP) - chemin sandbox Packages\Claude_*
#  - Claude Desktop (classique) - chemin %APPDATA%\Claude
#
# Comportement:
#  - OneDrive stocke UNIQUEMENT la section "mcpServers" (Claude-Sync\mcp_servers.json)
#  - Le fichier local Claude conserve ses "preferences" device-specific (nom de machine,
#    sessions epinglees, etc.) qu'on ne veut PAS synchroniser entre machines
#  - Le script merge mcpServers depuis OneDrive vers le fichier local, en preservant
#    le reste du fichier local intact
#
# Modes (-Direction):
#  - auto : pousse vers OneDrive si local plus recent, sinon tire depuis OneDrive (default)
#  - pull : ecrase mcpServers locaux avec ceux de OneDrive
#  - push : ecrase OneDrive avec mcpServers locaux

param(
    [string]$OneDrivePath = "$env:USERPROFILE\OneDrive - Guestify",
    [ValidateSet('auto', 'pull', 'push')]
    [string]$Direction = 'auto'
)

$ErrorActionPreference = "Stop"

# --- Detection du chemin Claude Desktop ---
$uwpFile = "$env:LOCALAPPDATA\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json"
$classicFile = "$env:APPDATA\Claude\claude_desktop_config.json"

if (Test-Path $uwpFile) {
    $localFile = $uwpFile
    $variant = "UWP (Microsoft Store)"
} elseif (Test-Path $classicFile) {
    $localFile = $classicFile
    $variant = "Classique"
} else {
    throw "Claude Desktop introuvable. Chemins testes :`n  - $uwpFile`n  - $classicFile"
}

$oneDriveSyncDir = "$OneDrivePath\Claude-Sync"
$oneDriveSyncFile = "$oneDriveSyncDir\mcp_servers.json"

Write-Host "=== Claude Desktop MCP Config Sync ===" -ForegroundColor Cyan
Write-Host "Variante detectee : $variant"
Write-Host "Fichier local     : $localFile"
Write-Host "Fichier OneDrive  : $oneDriveSyncFile"
Write-Host ""

# --- Helpers ---
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

function Write-JsonNoBom {
    param([string]$Path, $Object)
    $json = $Object | ConvertTo-Json -Depth 20
    [System.IO.File]::WriteAllText($Path, $json, $utf8NoBom)
}

function Backup-LocalFile {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$localFile.backup-$stamp"
    Copy-Item $localFile $backup -Force
    Write-Host "Backup local cree : $backup" -ForegroundColor DarkGray
}

function Push-ToOneDrive {
    $local = Get-Content $localFile -Raw | ConvertFrom-Json
    if (-not ($local.PSObject.Properties.Name -contains 'mcpServers')) {
        Write-Host "Le fichier local ne contient pas de mcpServers, rien a pousser." -ForegroundColor Yellow
        return
    }
    if (-not (Test-Path $oneDriveSyncDir)) {
        New-Item -ItemType Directory -Path $oneDriveSyncDir -Force | Out-Null
    }
    $payload = [ordered]@{ mcpServers = $local.mcpServers }
    Write-JsonNoBom -Path $oneDriveSyncFile -Object $payload
    $count = $local.mcpServers.PSObject.Properties.Name.Count
    Write-Host "Pousse $count serveurs MCP vers OneDrive." -ForegroundColor Green
}

function Pull-FromOneDrive {
    if (-not (Test-Path $oneDriveSyncFile)) {
        Write-Host "Aucune config OneDrive a $oneDriveSyncFile, rien a tirer." -ForegroundColor Yellow
        return
    }
    Backup-LocalFile

    $local = Get-Content $localFile -Raw | ConvertFrom-Json
    $cloud = Get-Content $oneDriveSyncFile -Raw | ConvertFrom-Json

    if ($local.PSObject.Properties.Name -contains 'mcpServers') {
        $local.mcpServers = $cloud.mcpServers
    } else {
        $local | Add-Member -NotePropertyName 'mcpServers' -NotePropertyValue $cloud.mcpServers -Force
    }
    Write-JsonNoBom -Path $localFile -Object $local
    $count = $cloud.mcpServers.PSObject.Properties.Name.Count
    Write-Host "Injecte $count serveurs MCP depuis OneDrive dans le fichier local." -ForegroundColor Green
    Write-Host "(Section 'preferences' locale preservee.)" -ForegroundColor DarkGray
}

# --- Execution ---
switch ($Direction) {
    'push' { Push-ToOneDrive }
    'pull' { Pull-FromOneDrive }
    'auto' {
        if (-not (Test-Path $oneDriveSyncFile)) {
            Write-Host "Setup initial : pousse la config locale vers OneDrive." -ForegroundColor Cyan
            Push-ToOneDrive
        } else {
            $localMtime = (Get-Item $localFile).LastWriteTime
            $cloudMtime = (Get-Item $oneDriveSyncFile).LastWriteTime
            if ($localMtime -gt $cloudMtime) {
                Write-Host "Local plus recent ($localMtime > $cloudMtime) -> push." -ForegroundColor Cyan
                Push-ToOneDrive
            } elseif ($cloudMtime -gt $localMtime) {
                Write-Host "OneDrive plus recent ($cloudMtime > $localMtime) -> pull." -ForegroundColor Cyan
                Pull-FromOneDrive
            } else {
                Write-Host "Deja synchronise." -ForegroundColor Green
            }
        }
    }
}

# --- Verification finale ---
Write-Host ""
$final = Get-Content $localFile -Raw | ConvertFrom-Json
$count = if ($final.mcpServers) { $final.mcpServers.PSObject.Properties.Name.Count } else { 0 }
Write-Host "Etat final : $count serveurs MCP dans le fichier local." -ForegroundColor Green
$bytes = [System.IO.File]::ReadAllBytes($localFile)
if ($bytes[0] -ne 0x7B) {
    Write-Host "ATTENTION : le fichier ne commence pas par '{' (premier octet 0x$('{0:X2}' -f $bytes[0])). BOM ou corruption ?" -ForegroundColor Red
}
