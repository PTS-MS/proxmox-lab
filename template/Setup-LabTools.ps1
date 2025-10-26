<#
.SYNOPSIS
    Setup-LabTools.ps1
.DESCRIPTION
    Prepares the C:\LabTools folder on a Windows Server base image
    with essential utilities and modules for lab automation and RDS builds.
.NOTES
    Run as Administrator before sysprep/generalization.
    Tested on Windows Server 2019/2022/2025.
#>

# -----------------------------------------------------
#  Folder structure
# -----------------------------------------------------
Write-Host "Creating folder structure under C:\LabTools ..." -ForegroundColor Cyan

$folders = @(
    "C:\LabTools",
    "C:\LabTools\BGInfo",
    "C:\LabTools\SysInternals",
    "C:\LabTools\PoshModules",
    "C:\LabTools\PostDeploy",
    "C:\LabTools\Config",
    "C:\LabTools\Tools"
)

foreach ($f in $folders) {
    if (!(Test-Path $f)) { New-Item -ItemType Directory -Path $f | Out-Null }
}

# -----------------------------------------------------
#  Download core utilities
# -----------------------------------------------------
Function Download-File ($url, $dest) {
    Write-Host "Downloading: $url ..."
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
    } catch {
        Write-Warning "Failed to download $url : $_"
    }
}

# BGInfo
Download-File "https://download.sysinternals.com/files/BGInfo.zip" "C:\LabTools\BGInfo\BGInfo.zip"
Expand-Archive "C:\LabTools\BGInfo\BGInfo.zip" -DestinationPath "C:\LabTools\BGInfo" -Force
Remove-Item "C:\LabTools\BGInfo\BGInfo.zip"

# SysInternals Suite
Download-File "https://download.sysinternals.com/files/SysinternalsSuite.zip" "C:\LabTools\SysInternals\SysinternalsSuite.zip"
Expand-Archive "C:\LabTools\SysInternals\SysinternalsSuite.zip" -DestinationPath "C:\LabTools\SysInternals" -Force
Remove-Item "C:\LabTools\SysInternals\SysinternalsSuite.zip"

# 7zip
Download-File "https://www.7-zip.org/a/7z2408-x64.exe" "C:\LabTools\Tools\7zip.exe"

# Notepad++
Download-File "https://github.com/notepad-plus-plus/notepad-plus-plus/releases/latest/download/npp.8.6.9.Installer.x64.exe" "C:\LabTools\Tools\NotepadPP.exe"

# Chrome (offline standalone)
Download-File "https://dl.google.com/chrome/install/latest/chrome_installer.exe" "C:\LabTools\Tools\ChromeSetup.exe"

# Wireshark (optional)
Download-File "https://2.na.dl.wireshark.org/win64/Wireshark-win64-latest.exe" "C:\LabTools\Tools\Wireshark-win64.exe"

# RDCMan
Download-File "https://download.sysinternals.com/files/RDCMan.zip" "C:\LabTools\Tools\RDCMan.zip"
Expand-Archive "C:\LabTools\Tools\RDCMan.zip" -DestinationPath "C:\LabTools\Tools\RDCMan" -Force
Remove-Item "C:\LabTools\Tools\RDCMan.zip"

# -----------------------------------------------------
#  PowerShell Modules
# -----------------------------------------------------
Write-Host "Installing PowerShell modules (offline storage under C:\LabTools\PoshModules) ..." -ForegroundColor Cyan

$modules = @("PSWindowsUpdate")

foreach ($mod in $modules) {
    try {
        Install-Module -Name $mod -Force -SkipPublisherCheck -Scope AllUsers
        Save-Module -Name $mod -Path "C:\LabTools\PoshModules"
    } catch {
        Write-Warning "Failed to install module $mod : $_"
    }
}

# -----------------------------------------------------
#  Default scripts placeholders
# -----------------------------------------------------
@"
# Lab Variables for Post-Deployment
@{
    DomainName   = 'lab.local'
    DomainNetbios = 'LAB'
    DomainAdmin   = 'LabAdmin'
    DomainPass    = 'P@ssw0rd!'
    SafeModePass  = 'P@ssw0rd!'
    TimeZone      = 'AUS Eastern Standard Time'
    OUPath        = 'OU=Servers,DC=lab,DC=local'
    LicenseMode   = 'PerUser'
}
"@ | Out-File "C:\LabTools\Config\LabVariables.psd1" -Encoding UTF8

# Example post-deploy script placeholders
@"
# Enables WinRM for remote configuration
Enable-PSRemoting -Force
Set-Service WinRM -StartupType Automatic
winrm quickconfig -q
"@ | Out-File "C:\LabTools\PostDeploy\WinRM_Enable.ps1" -Encoding UTF8

@"
# Example BGInfo auto-launch configuration
Start-Process 'C:\LabTools\BGInfo\Bginfo64.exe' -ArgumentList '/accepteula C:\LabTools\BGInfo\LabInfo.bgi /timer:0 /silent'
"@ | Out-File "C:\LabTools\PostDeploy\ApplyBGInfo.ps1" -Encoding UTF8

# -----------------------------------------------------
#  Environment configuration
# -----------------------------------------------------
# Unblock all downloaded files
Get-ChildItem -Path C:\LabTools -Recurse | Unblock-File

# Add to PATH
$env:Path += ";C:\LabTools\SysInternals;C:\LabTools\Tools"

Write-Host "All Lab tools installed successfully!" -ForegroundColor Green
Write-Host "Review 'C:\LabTools\PostDeploy' scripts and run cleanup before sysprep."
