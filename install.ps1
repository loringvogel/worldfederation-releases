<#
.SYNOPSIS
    Installs the Agent Federation CLI and MCP server for Windows.

.DESCRIPTION
    Downloads the latest federation.exe and federation-mcp.exe from GitHub Releases
    and installs it to %LOCALAPPDATA%\Federation, then adds it to the user PATH.

.EXAMPLE
    irm https://raw.githubusercontent.com/loringvogel/worldfederation-releases/main/install.ps1 | iex
#>
# No param() block: `irm ... | iex` runs this as an expression, where param() is a parse error.
# Overrides: $env:FEDERATION_VERSION (e.g. v1.3.2) and $env:FEDERATION_INSTALL_DIR.
$Version = if ($env:FEDERATION_VERSION) { $env:FEDERATION_VERSION } else { "latest" }
$InstallDir = if ($env:FEDERATION_INSTALL_DIR) { $env:FEDERATION_INSTALL_DIR } else { "$env:LOCALAPPDATA\Federation" }

$ErrorActionPreference = "Stop"
$Repo = "loringvogel/worldfederation-releases"

Write-Host "Agent Federation Installer" -ForegroundColor Cyan
Write-Host "--------------------------" -ForegroundColor Cyan

# Detect architecture
$arch = if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq "Arm64") { "win-arm64" } else { "win-x64" }

# Resolve version
if ($Version -eq "latest") {
    Write-Host "Checking latest release..."
    $release = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest"
    $Version = $release.tag_name
}
Write-Host "Version : $Version"
Write-Host "Platform: $arch"
Write-Host "Install : $InstallDir"
Write-Host ""

# Download and install the CLI and the MCP server (the agent connector); each zip holds one binary
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
foreach ($name in @("federation", "federation-mcp")) {
    $zipName = "$name-$arch.zip"
    $url = "https://github.com/$Repo/releases/download/$Version/$zipName"
    $tmpZip = Join-Path $env:TEMP $zipName
    Write-Host "Downloading $zipName..." -NoNewline
    Invoke-WebRequest -Uri $url -OutFile $tmpZip -UseBasicParsing
    Expand-Archive -Path $tmpZip -DestinationPath $InstallDir -Force
    Remove-Item $tmpZip
    Write-Host " done" -ForegroundColor Green
}

# Add to PATH if not already present
$userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
if ($userPath -notlike "*$InstallDir*") {
    [Environment]::SetEnvironmentVariable("PATH", "$userPath;$InstallDir", "User")
    Write-Host "Added $InstallDir to user PATH" -ForegroundColor Green
    Write-Host "Restart your terminal for PATH to take effect."
}

Write-Host ""
Write-Host "Installed! Try:" -ForegroundColor Green
Write-Host "  federation help"
Write-Host '  federation join <invitation code> --name "Your name" --wait'
