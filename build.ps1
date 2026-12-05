#!/usr/bin/env pwsh
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$buildProj = Join-Path $repoRoot 'Build\Build.fsproj'
$outDir = Join-Path $repoRoot '.artifacts\build'
$exeName = if ($IsWindows) { 'ClefSpec.Build.exe' } else { 'ClefSpec.Build' }
$exePath = Join-Path $outDir $exeName
$stampPath = Join-Path $outDir '.stamp'

# Compute deterministic SHA256 stamp over Build/** inputs (excluding bin/obj)
$inputs = Get-ChildItem -Path (Join-Path $repoRoot 'Build') -Recurse -File |
    Where-Object { $_.FullName -notmatch '[\\/](bin|obj)[\\/]' } |
    Sort-Object FullName

$sha = [System.Security.Cryptography.SHA256]::Create()
$ms = New-Object System.IO.MemoryStream
$utf8 = New-Object System.Text.UTF8Encoding($false)
foreach ($f in $inputs) {
    $rel = $f.FullName.Substring($repoRoot.Length).Replace('\', '/')
    $nb = $utf8.GetBytes($rel + "`n")
    $ms.Write($nb, 0, $nb.Length)
    $fb = [System.IO.File]::ReadAllBytes($f.FullName)
    $ms.Write($fb, 0, $fb.Length)
}
$currentStamp = [Convert]::ToHexString($sha.ComputeHash($ms.ToArray()))
$ms.Dispose()
$sha.Dispose()

$needsPublish = -not (Test-Path -LiteralPath $exePath) -or
                -not (Test-Path -LiteralPath $stampPath) -or
                ((Get-Content -LiteralPath $stampPath -Raw).Trim() -ne $currentStamp)

if ($needsPublish) {
    Write-Host '[spec-build] Publishing NativeAOT Build executable...' -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    & dotnet publish $buildProj -c Release -p:PublishAot=true -o $outDir --nologo
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    [System.IO.File]::WriteAllText($stampPath, $currentStamp, $utf8)
}

& $exePath @args
exit $LASTEXITCODE
