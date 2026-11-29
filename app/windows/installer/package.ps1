<#
.SYNOPSIS
  Builds the Windows release packages: a portable zip and an Inno Setup
  installer, written to dist/ at the repo root.

.DESCRIPTION
  The version comes from app/pubspec.yaml (`version: 0.1.0+1` gives 0.1.0).
  Run build_runner first (generated code is not committed). Inno Setup 6
  must be installed; ISCC.exe is looked up on PATH and in Program Files.

.PARAMETER SkipBuild
  Package the existing Release build instead of running `flutter build`.

.PARAMETER SkipInstaller
  Only make the zip.

.NOTES
  Also writes dist/SHA256SUMS.txt: one `<sha256>  <file>` line per package,
  the format `sha256sum -c` reads.
#>
[CmdletBinding()]
param(
  [switch] $SkipBuild,
  [switch] $SkipInstaller
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$appDir = Join-Path $repoRoot 'app'
$distDir = Join-Path $repoRoot 'dist'
$releaseDir = Join-Path $appDir 'build\windows\x64\runner\Release'

# Writes SHA256SUMS.txt for the packages of this version in dist/.
function Write-Checksums {
  $lines = Get-ChildItem $distDir -File |
    Where-Object { $_.Name -like "StashOfExile2-$version-*" } |
    Sort-Object Name |
    ForEach-Object {
      "$((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower())  $($_.Name)"
    }
  $sums = Join-Path $distDir 'SHA256SUMS.txt'
  [IO.File]::WriteAllText($sums, (($lines -join "`n") + "`n"),
    [Text.UTF8Encoding]::new($false))
  Write-Host "Wrote $sums"
  $lines | ForEach-Object { Write-Host "  $_" }
}

$versionLine = Select-String -Path (Join-Path $appDir 'pubspec.yaml') `
  -Pattern '^version:\s*(\d+\.\d+\.\d+)' | Select-Object -First 1
if (-not $versionLine) { throw 'No version in app/pubspec.yaml.' }
$version = $versionLine.Matches[0].Groups[1].Value
Write-Host "Packaging StashOfExile2 $version"

if (-not $SkipBuild) {
  Push-Location $appDir
  try {
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'flutter build windows failed.' }
  } finally {
    Pop-Location
  }
}
if (-not (Test-Path (Join-Path $releaseDir 'stashofexile2.exe'))) {
  throw "No Release build at $releaseDir."
}

New-Item -ItemType Directory -Force $distDir | Out-Null

# Portable zip: one top-level folder with the app, the license and notices.
$name = "StashOfExile2-$version"
$staging = Join-Path $distDir $name
if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
New-Item -ItemType Directory $staging | Out-Null
Copy-Item -Recurse (Join-Path $releaseDir '*') $staging
Get-ChildItem $staging -Recurse -Include '*.pdb', '*.msix' | Remove-Item -Force
Copy-Item (Join-Path $repoRoot 'LICENSE') $staging
Copy-Item (Join-Path $repoRoot 'THIRD_PARTY_NOTICES.txt') $staging

$zip = Join-Path $distDir "$name-windows-x64.zip"
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path $staging -DestinationPath $zip
Remove-Item -Recurse -Force $staging
Write-Host "Wrote $zip"

if ($SkipInstaller) {
  Write-Checksums
  return
}

$iscc = (Get-Command 'ISCC.exe' -ErrorAction SilentlyContinue)?.Source
if (-not $iscc) {
  $iscc = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
  ) | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) { throw 'Inno Setup 6 (ISCC.exe) not found.' }

& $iscc "/DAppVersion=$version" "/DSourceDir=$releaseDir" `
  "/DOutputDir=$distDir" (Join-Path $PSScriptRoot 'stashofexile2.iss')
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed.' }
Write-Host "Wrote $(Join-Path $distDir "$name-setup.exe")"

Write-Checksums
