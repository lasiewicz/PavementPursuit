# Packages source/ into a zip and sideloads it to a Roku device in developer mode.
# Usage: ./deploy.ps1
# Config comes from environment variables, optionally loaded from deploy.local.ps1
# (gitignored - copy deploy.local.ps1.example to create your own).

param(
    [string]$AppName = "pavementpursuit"
)

$ErrorActionPreference = "Stop"

$localConfig = Join-Path $PSScriptRoot "deploy.local.ps1"
if (Test-Path $localConfig) {
    . $localConfig
}

$RokuIP = $env:ROKU_DEV_TARGET
$RokuUser = if ($env:ROKU_DEV_USER) { $env:ROKU_DEV_USER } else { "rokudev" }
$RokuPassword = $env:ROKU_DEV_PASSWORD

if (-not $RokuIP) {
    throw "ROKU_DEV_TARGET is not set. Copy deploy.local.ps1.example to deploy.local.ps1 and fill in your device's IP."
}
if (-not $RokuPassword) {
    throw "ROKU_DEV_PASSWORD is not set. Copy deploy.local.ps1.example to deploy.local.ps1 and fill in your device's dev password."
}

$sourceDir = Join-Path $PSScriptRoot "source"
$distDir = Join-Path $PSScriptRoot "dist\apps"
$zipPath = Join-Path $distDir "$AppName.zip"

if (-not (Test-Path $distDir)) {
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
}
if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}

Write-Host "Packaging $sourceDir -> $zipPath"
# Compress-Archive writes backslash path separators on Windows, which Roku's
# firmware unzip rejects (the ZIP spec requires forward slashes). Build the
# archive manually via System.IO.Compression so entry names use "/".
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$zipStream = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    Get-ChildItem -Path $sourceDir -Recurse -File | ForEach-Object {
        $relativePath = $_.FullName.Substring($sourceDir.Length + 1) -replace '\\', '/'
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $zipStream, $_.FullName, $relativePath,
            [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally {
    $zipStream.Dispose()
}

Write-Host "Installing $AppName.zip to $RokuIP ..."
# Deliberately not deleting the existing dev channel first - Roku's own
# install page submits mysubmit=Install even when replacing an existing
# app (the button just displays as "Replace"), and an explicit Delete
# wipes the channel's roRegistry data.
$responseLines = & curl.exe --user "${RokuUser}:${RokuPassword}" --digest --silent --show-error `
    -F "mysubmit=Install" -F "archive=@$zipPath" `
    "http://$RokuIP/plugin_install"
$response = $responseLines -join "`n"

$responsePath = Join-Path $PSScriptRoot "dist\last-install-response.html"
$response | Out-File $responsePath -Encoding utf8

# The install page can emit more than one <font color="red"> status banner
# (e.g. "Application Received..." followed by a separate compile-failure
# message) - only checking the first match hides real failures.
$statusMatches = [regex]::Matches($response, '<font color="red">(.*?)</font>')
foreach ($m in $statusMatches) {
    Write-Host "Result: $($m.Groups[1].Value)"
}
if ($statusMatches.Count -eq 0) {
    Write-Host "Install request sent - no status banner detected in the response."
}

if ($response -match "Install Failure") {
    throw "Install failed - see $responsePath for the full response."
}

Write-Host "Launching dev channel on $RokuIP ..."
& curl.exe --silent --show-error -X POST "http://${RokuIP}:8060/launch/dev" | Out-Null
