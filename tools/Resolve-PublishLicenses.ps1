[CmdletBinding()]
param([Parameter(Mandatory)][string]$Evidence,
      [Parameter(Mandatory)][string]$Destination,
      [Parameter(Mandatory)][string]$Runtime)
$ErrorActionPreference = 'Stop'
$lines = @(Get-Content -LiteralPath $Evidence)
$hosts = @($lines | Where-Object { $_.StartsWith('host|') })
if ($hosts.Count -ne 1) { throw 'Expected exactly one single-file host.' }
$hostFile = $hosts[0].Substring(5)
if (!(Test-Path -LiteralPath $hostFile -PathType Leaf)) { throw 'Missing resolved single-file host.' }
$hostRoot = Split-Path (Split-Path (Split-Path (Split-Path $hostFile -Parent) -Parent) -Parent) -Parent
$hostId = "Microsoft.NETCore.App.Host.$Runtime"
$hostVersion = Split-Path $hostRoot -Leaf
if ((Split-Path (Split-Path $hostRoot -Parent) -Leaf) -ine $hostId) { throw 'Unexpected host pack.' }
$packs = @{}
foreach ($line in $lines | Where-Object { !$_.StartsWith('host|') }) {
    $parts = $line.Split('|')
    if ($parts.Count -ne 3 -or $parts[0] -ine "Microsoft.NETCore.App.Runtime.$Runtime" -or !$parts[1]) { throw "Unexpected runtime asset: $line" }
    $dir = Split-Path $parts[2] -Parent
    while ($dir -and (Split-Path $dir -Leaf) -ine $parts[1]) { $dir = Split-Path $dir -Parent }
    if (!$dir -or (Split-Path (Split-Path $dir -Parent) -Leaf) -ine $parts[0]) { throw "Cannot identify runtime pack: $line" }
    $packs[$dir] = @{ id=$parts[0]; version=$parts[1] }
}
if ($packs.Count -ne 1) { throw 'Expected exactly one CoreCLR runtime pack.' }
$records = @()
foreach ($dir in $packs.Keys) {
    $records += @{ role='runtime'; id=$packs[$dir].id; version=$packs[$dir].version; directory=$dir }
}
$records += @{ role='apphost'; id=$hostId; version=$hostVersion; directory=$hostRoot }
foreach ($record in $records) {
    $source = $record.directory
    $temp = $null
    try {
        if (!(Test-Path (Join-Path $source 'LICENSE.TXT')) -or !(Test-Path (Join-Path $source 'THIRD-PARTY-NOTICES.TXT'))) {
            if ($record.role -ne 'apphost') { throw 'Runtime notices missing.' }
            if ($record.version -notmatch '^\d+\.\d+\.\d+([-.][a-zA-Z0-9.-]+)?$') { throw 'Unexpected host version.' }
            $temp = Join-Path ([IO.Path]::GetTempPath()) ('git-snitch-notices-' + [guid]::NewGuid())
            New-Item -ItemType Directory -Path $temp | Out-Null
            $id = $record.id.ToLowerInvariant(); $version = $record.version.ToLowerInvariant()
            $url = "https://api.nuget.org/v3-flatcontainer/$id/$version/$id.$version.nupkg"
            $package = Join-Path $temp 'pack.zip'
            Invoke-WebRequest -Uri $url -OutFile $package
            $source = Join-Path $temp 'pack'
            Expand-Archive -LiteralPath $package -DestinationPath $source
            $relativeHost = "runtimes/$Runtime/native/$(Split-Path $hostFile -Leaf)"
            $matchingHost = Join-Path $source $relativeHost
            if ((Get-FileHash -LiteralPath $matchingHost).Hash -ne (Get-FileHash -LiteralPath $hostFile).Hash) { throw 'Downloaded host does not match resolved host.' }
            $record.noticeSource = $url
            $record.packageSha256 = (Get-FileHash -LiteralPath $package).Hash
        } else { $record.noticeSource = 'resolved-pack' }
        $target = Join-Path $Destination "licenses/dotnet-$($record.role)"
        New-Item -ItemType Directory -Path $target -Force | Out-Null
        foreach ($name in @('LICENSE.TXT','THIRD-PARTY-NOTICES.TXT')) {
            $file = Get-Item -LiteralPath (Join-Path $source $name)
            if ($file.Length -eq 0) { throw "Empty notice: $name" }
            Copy-Item -LiteralPath $file.FullName -Destination $target
        }
    } finally { if ($temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }
    $record.Remove('directory')
}
$files = @(Get-ChildItem -LiteralPath $Destination -File -Recurse -Force | ForEach-Object {
    @{ path=[IO.Path]::GetRelativePath($Destination,$_.FullName).Replace('\','/'); sha256=(Get-FileHash -LiteralPath $_.FullName).Hash }
})
@{ schemaVersion=1; runtime=$Runtime; packs=$records; files=$files } | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $Destination 'publish-manifest.json') -Encoding utf8NoBOM
