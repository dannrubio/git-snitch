[CmdletBinding()]
param([ValidateSet('win-x64','win-arm64','linux-x64','linux-arm64','osx-x64','osx-arm64')][string[]]$Runtime = @('win-x64','win-arm64','linux-x64','linux-arm64','osx-x64','osx-arm64'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
foreach ($rid in ($Runtime | Select-Object -Unique)) {
    $destination = Join-Path $root "publish/$rid"
    if (Test-Path -LiteralPath $destination) { throw "Output already exists: $destination. Move or remove it before publishing." }
    $evidence = Join-Path ([IO.Path]::GetTempPath()) ('git-snitch-packs-' + [guid]::NewGuid() + '.txt')
    $targets = Join-Path $PSScriptRoot 'Capture-PublishPacks.targets'
    try {
    dotnet publish (Join-Path $root 'GitSnitch/GitSnitch.csproj') -c Release -r $rid --self-contained true -p:PublishSingleFile=true -p:PublishTrimmed=false -p:DebugType=None -p:DebugSymbols=false -warnaserror "-p:CustomAfterMicrosoftCommonTargets=$targets" "-p:GitSnitchPackEvidence=$evidence" -o $destination
    if ($LASTEXITCODE -ne 0) { throw "Publish failed: $rid" }
    $name = if ($rid.StartsWith('win-')) { 'git-snitch.exe' } else { 'git-snitch' }
    if (!(Test-Path -LiteralPath (Join-Path $destination $name) -PathType Leaf)) { throw "Missing executable: $rid" }
    & (Join-Path $PSScriptRoot 'Resolve-PublishLicenses.ps1') -Evidence $evidence -Destination $destination -Runtime $rid
    & (Join-Path $PSScriptRoot 'Test-DistributionPackage.ps1') -Directory $destination -Runtime $rid
    Write-Host "Published $rid (runtime verification pending)."
    } catch {
        if (Test-Path -LiteralPath $destination) { Remove-Item -LiteralPath $destination -Recurse -Force }
        throw
    } finally { Remove-Item -LiteralPath $evidence -Force -ErrorAction SilentlyContinue }
}
