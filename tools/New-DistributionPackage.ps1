[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet('win-x64','win-arm64','linux-x64','linux-arm64','osx-x64','osx-arm64')][string]$Runtime)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$license = Join-Path $root 'LICENSE'
if (!(Test-Path -LiteralPath $license -PathType Leaf)) { throw 'Repository-wide LICENSE required before distribution packaging.' }
$normalized = (Get-Content -LiteralPath $license -Raw).Trim() -replace '\r\n',"`n"
$sha = [Security.Cryptography.SHA256]::Create()
try { $licenseHash = [Convert]::ToHexString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($normalized))) } finally { $sha.Dispose() }
if ($licenseHash -ine 'c81a3a86f1a1af365d24b44b77d204198b883d38c9191a231649ff72964e648d') { throw 'Root MIT license differs from approved text.' }
$source = Join-Path $root "publish/$Runtime"
$name = if ($Runtime.StartsWith('win-')) { 'git-snitch.exe' } else { 'git-snitch' }
if (!(Test-Path -LiteralPath (Join-Path $source $name) -PathType Leaf)) { throw 'Publish this runtime first.' }
& (Join-Path $PSScriptRoot 'Test-DistributionPackage.ps1') -Directory $source -Runtime $Runtime
$dist = Join-Path $root 'artifacts/distribution'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$base = "git-snitch-$Runtime"
$extension = if ($Runtime.StartsWith('win-')) { '.zip' } else { '.tar.gz' }
$archive = Join-Path $dist ($base + $extension)
if ((Test-Path -LiteralPath $archive) -or (Test-Path -LiteralPath "$archive.sha256")) { throw 'Distribution output already exists.' }
$stage = Join-Path ([IO.Path]::GetTempPath()) ('git-snitch-package-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $stage | Out-Null
try {
    Get-ChildItem -LiteralPath $source -Force | Copy-Item -Destination $stage -Recurse -Force
    Copy-Item -LiteralPath $license,(Join-Path $root 'README.md'),(Join-Path $root 'CHANGELOG.md') -Destination $stage
    & (Join-Path $PSScriptRoot 'Test-DistributionPackage.ps1') -Directory $stage -Runtime $Runtime -Extracted
    if ($Runtime.StartsWith('win-')) {
        Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $archive
    } else {
        if ($env:OS -eq 'Windows_NT') { throw 'Package Unix targets on Unix to preserve executable permissions.' }
        & chmod +x (Join-Path $stage $name)
        if ($LASTEXITCODE -ne 0) { throw 'chmod failed.' }
        & tar -czf $archive -C $stage .
        if ($LASTEXITCODE -ne 0) { throw 'tar failed.' }
    }
    $hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::WriteAllText("$archive.sha256", "$hash  $([IO.Path]::GetFileName($archive))`n", [Text.UTF8Encoding]::new($false))
    Write-Host "Packaged $archive (not a runtime verification or release approval)."
} catch {
    Remove-Item -LiteralPath $archive,"$archive.sha256" -Force -ErrorAction SilentlyContinue
    throw
} finally { Remove-Item -LiteralPath $stage -Recurse -Force }
