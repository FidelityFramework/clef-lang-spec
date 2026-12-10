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
    $stageDir = Join-Path $outDir '.stage'
    if (Test-Path -LiteralPath $stageDir) { Remove-Item -LiteralPath $stageDir -Recurse -Force }
    & dotnet publish $buildProj -c Release -p:PublishAot=true -o $stageDir --nologo
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Get-ChildItem -LiteralPath $outDir -Filter '*.old' -ErrorAction SilentlyContinue | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
    }
    foreach ($f in Get-ChildItem -LiteralPath $stageDir -File) {
        $dest = Join-Path $outDir $f.Name
        if (Test-Path -LiteralPath $dest) {
            try {
                Move-Item -LiteralPath $f.FullName -Destination $dest -Force -ErrorAction Stop
            } catch {
                $backup = "$dest.$([System.Guid]::NewGuid().ToString('N').Substring(0,8)).old"
                Move-Item -LiteralPath $dest -Destination $backup -Force
                Move-Item -LiteralPath $f.FullName -Destination $dest -Force
            }
        } else {
            Move-Item -LiteralPath $f.FullName -Destination $dest -Force
        }
    }
    Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
    [System.IO.File]::WriteAllText($stampPath, $currentStamp, $utf8)
}

& $exePath @args
exit $LASTEXITCODE
