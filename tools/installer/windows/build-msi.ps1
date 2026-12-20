$ErrorActionPreference = "Stop"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "../../..")).Path
$Site = Join-Path $Root "site"
$Output = Join-Path $Root "dist/installers"

Push-Location $Root

try {
    $Package = Get-Content "package.json" -Raw | ConvertFrom-Json
    $Version = $Package.version

    if ($Version -notmatch '^\d+\.\d+\.\d+$') {
        throw "Invalid MSI version: $Version"
    }

    $RequiredFiles = @(
        "site/manifests/word.manifest.xml"
        "site/manifests/excel.manifest.xml"
        "site/manifests/outlook.manifest.xml"
        "site/manifests/powerpoint.manifest.xml"
        "site/LICENSE"
        "site/THIRD_PARTY_NOTICES.md"
        "tools/installer/INSTALL.txt"
        "tools/installer/windows/package.wxs"
    )

    foreach ($File in $RequiredFiles) {
        if (-not (Test-Path (Join-Path $Root $File) -PathType Leaf)) {
            throw "Required file not found: $File"
        }
    }

    if (-not (Get-Command wix -ErrorAction SilentlyContinue)) {
        throw "WiX Toolset is not installed."
    }

    New-Item `
        -ItemType Directory `
        -Path $Output `
        -Force | Out-Null

    $Installer = Join-Path $Output `
        "Open-OfficeUI-$Version-x64.msi"

    # Build native Windows Installer package
    wix build `
        "tools/installer/windows/package.wxs" `
        -arch x64 `
        -d "ProductVersion=$Version" `
        -d "ProjectDir=$Root" `
        -d "SiteDir=$Site" `
        -pdbtype none `
        -o "$Installer"

    if ($LASTEXITCODE -ne 0) {
        throw "MSI build failed with exit code $LASTEXITCODE"
    }

    if (-not (Test-Path $Installer -PathType Leaf)) {
        throw "MSI installer was not created."
    }

    Write-Host "Installer successfully created:"
    Write-Host $Installer
}
finally {
    Pop-Location
}
