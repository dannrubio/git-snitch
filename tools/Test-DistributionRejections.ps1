#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('win-x64','win-arm64','linux-x64','linux-arm64','osx-x64','osx-arm64')]
    [string]$Runtime
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path $PSScriptRoot -Parent
$validator = Join-Path $PSScriptRoot 'Test-DistributionPackage.ps1'
$packager = Join-Path $PSScriptRoot 'New-DistributionPackage.ps1'
$published = Join-Path $root "publish/$Runtime"
$extension = if ($Runtime.StartsWith('win-')) { '.zip' } else { '.tar.gz' }
$archive = Join-Path $root "artifacts/distribution/git-snitch-$Runtime$extension"
$checksum = "$archive.sha256"
$exe = if ($Runtime.StartsWith('win-')) { 'git-snitch.exe' } else { 'git-snitch' }
$pwsh = (Get-Process -Id $PID).Path
function Get-Sha([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
function Invoke-Child([string]$Script, [string[]]$Arguments) {
    $output = & $pwsh -NoProfile -NonInteractive -File $Script @Arguments 2>&1
    $code = $LASTEXITCODE
    $message = ($output | Out-String)
    # Strip terminal color escapes before matching diagnostics.
    $message = $message -replace '\x1b\[[0-?]*[ -/]*[@-~]', ''
    [pscustomobject]@{ ExitCode = $code; Output = $message }
}
function Assert-Baseline([string]$Path, [switch]$Extracted) {
    $arguments = @('-Directory', $Path, '-Runtime', $Runtime)
    if ($Extracted) { $arguments += '-Extracted' }
    $result = Invoke-Child $validator $arguments
    if ($result.ExitCode -ne 0) { throw "Baseline validation failed: $($result.Output)" }
    Write-Host "Baseline passed: $Path"
}
foreach ($path in @($validator,$packager,$archive,$checksum)) {
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing prerequisite: $path" }
}
$archiveBefore = Get-Sha $archive
$checksumBefore = Get-Sha $checksum
$expected = ((Get-Content -LiteralPath $checksum -Raw).Trim() -split '\s+')[0]
if ($expected -notmatch '^[0-9a-fA-F]{64}$' -or $archiveBefore -ine $expected) { throw 'Archive checksum mismatch.' }
$variant = if ($Runtime.StartsWith('win-')) { 'Git-Snitch.exe' } else { 'Git-Snitch' }
$cases = @(
    @{Id='NEG-01'; Name='Missing runtime license'; Action='Remove'; Path='licenses/dotnet-runtime/LICENSE.TXT'; Expected='(?s)Cannot find path.*LICENSE\.TXT'}
    @{Id='NEG-02'; Name='Missing runtime notices'; Action='Remove'; Path='licenses/dotnet-runtime/THIRD-PARTY-NOTICES.TXT'; Expected='(?s)Cannot find path.*THIRD-PARTY-NOTICES\.TXT'}
    @{Id='NEG-03'; Name='Missing apphost license'; Action='Remove'; Path='licenses/dotnet-apphost/LICENSE.TXT'; Expected='(?s)Cannot find path.*LICENSE\.TXT'}
    @{Id='NEG-04'; Name='Missing apphost notices'; Action='Remove'; Path='licenses/dotnet-apphost/THIRD-PARTY-NOTICES.TXT'; Expected='(?s)Cannot find path.*THIRD-PARTY-NOTICES\.TXT'}
    @{Id='NEG-05'; Name='Corrupted executable'; Action='Corrupt'; Path=$exe; Expected=('Invalid file: ' + [regex]::Escape($exe))}
    @{Id='NEG-06'; Name='Missing manifest'; Action='Remove'; Path='publish-manifest.json'; Expected='(?s)Cannot find path.*publish-manifest\.json'}
    @{Id='NEG-07'; Name='Incorrect manifest runtime'; Action='WrongRuntime'; Expected='Manifest schema or RID mismatch\.'}
    @{Id='NEG-08'; Name='Incorrect manifest schema'; Action='WrongSchema'; Expected='Manifest schema or RID mismatch\.'}
    @{Id='NEG-09'; Name='Unexpected file'; Action='UnexpectedFile'; Expected='Unexpected file: unexpected\.txt'}
    @{Id='NEG-10'; Name='Missing root MIT license'; Action='Remove'; Path='LICENSE'; Expected='Missing LICENSE'}
    @{Id='NEG-11'; Name='Modified root MIT license'; Action='Corrupt'; Path='LICENSE'; Expected='Extracted root license mismatch\.'}
    @{Id='NEG-12'; Name='Missing CHANGELOG.md'; Action='Remove'; Path='CHANGELOG.md'; Expected='Missing CHANGELOG\.md'}
    @{Id='NEG-13'; Name='Missing README.md'; Action='Remove'; Path='README.md'; Expected='Missing README\.md'}
    @{Id='NEG-14'; Name='Duplicate manifest entry'; Action='DuplicateEntry'; Expected='Unsafe or duplicate manifest path\.'}
    @{Id='NEG-15'; Name='Unsafe manifest path'; Action='UnsafePath'; Expected='Unsafe or duplicate manifest path\.'}
    @{Id='NEG-16'; Name='Existing distribution output'; Action='ExistingOutput'; Expected='Distribution output already exists\.'}
    @{Id='NEG-17'; Name='Unexpected manifest payload'; Action='ExtraPayload'; Expected='Unexpected manifest entry: unexpected\.txt'}
    @{Id='NEG-18'; Name='Missing required manifest payload'; Action='MissingPayload'; Expected='Missing manifest entry: licenses/dotnet-runtime/LICENSE\.TXT'}
    @{Id='NEG-19'; Name='Case-variant executable name'; Action='RenameCase'; Expected=('Unexpected file: ' + [regex]::Escape($variant))}
    @{Id='NEG-20'; Name='Case-variant root document'; Action='RenameDocument'; Expected='Unexpected file: readme\.md'}
    @{Id='NEG-21'; Name='Additional case-variant executable'; Action='ExtraCase'; Expected=('Unexpected file: ' + [regex]::Escape($variant))}
)
$work = Join-Path ([IO.Path]::GetTempPath()) ('git-snitch-rejections-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $baseline = Join-Path $work 'baseline'
    New-Item -ItemType Directory -Path $baseline | Out-Null
    if ($extension -eq '.zip') {
        Expand-Archive -LiteralPath $archive -DestinationPath $baseline
    } else {
        & tar -xzf $archive -C $baseline
        if ($LASTEXITCODE -ne 0) { throw 'Archive extraction failed.' }
    }
    Assert-Baseline $published
    Assert-Baseline $baseline -Extracted
    # Probe the actual fixture filesystem, not the OS name.
    $probe = Join-Path $work 'CaseProbe'
    Set-Content -LiteralPath $probe -Value 'probe'
    $caseSensitive = !(Test-Path -LiteralPath (Join-Path $work 'caseprobe'))
    Remove-Item -LiteralPath $probe
    $results = foreach ($case in $cases) {
        if ($case.Action -eq 'ExtraCase' -and !$caseSensitive) {
            Write-Host "$($case.Id): skipped (filesystem is case-insensitive)."
            [pscustomobject]@{Id=$case.Id; Scenario=$case.Name; ExitCode=$null; ReasonMatched=$null; Passed=$false; Skipped=$true; Seconds=0}
            continue
        }
        $testDir = Join-Path $work $case.Id
        try {
            if ($case.Action -ne 'ExistingOutput') {
                New-Item -ItemType Directory -Path $testDir | Out-Null
                Get-ChildItem -LiteralPath $baseline -Force | Copy-Item -Destination $testDir -Recurse -Force
                $manifestPath = Join-Path $testDir 'publish-manifest.json'
                switch ($case.Action) {
                    'Remove' { Remove-Item -LiteralPath (Join-Path $testDir $case.Path) -Force }
                    'Corrupt' {
                        $stream = [IO.File]::Open((Join-Path $testDir $case.Path), [IO.FileMode]::Append, [IO.FileAccess]::Write)
                        try { $stream.WriteByte(88) } finally { $stream.Dispose() }
                    }
                    'RenameCase' {
                        Move-Item -LiteralPath (Join-Path $testDir $exe) -Destination (Join-Path $testDir 'case-rename.tmp')
                        Move-Item -LiteralPath (Join-Path $testDir 'case-rename.tmp') -Destination (Join-Path $testDir $variant)
                        # On case-sensitive filesystems the required path is now missing.
                        if ($caseSensitive) { $case.Expected = '(?s)Cannot find path.*' + [regex]::Escape($exe) }
                    }
                    'RenameDocument' {
                        Move-Item -LiteralPath (Join-Path $testDir 'README.md') -Destination (Join-Path $testDir 'case-rename.tmp')
                        Move-Item -LiteralPath (Join-Path $testDir 'case-rename.tmp') -Destination (Join-Path $testDir 'readme.md')
                    }
                    'ExtraCase' {
                        Copy-Item -LiteralPath (Join-Path $testDir $exe) -Destination (Join-Path $testDir $variant)
                    }
                    'UnexpectedFile'  { Set-Content -LiteralPath (Join-Path $testDir 'unexpected.txt') -Value 'Regression fixture' }
                    default {
                        $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
                        switch ($case.Action) {
                            'WrongRuntime' { $manifest.runtime = if ($Runtime -eq 'linux-x64') { 'win-x64' } else { 'linux-x64' } }
                            'WrongSchema' { $manifest.schemaVersion = 999 }
                            'DuplicateEntry' { $manifest.files = @($manifest.files) + @($manifest.files[0]) }
                            'UnsafePath' { $manifest.files[0].path = '../outside.exe' }
                            'ExtraPayload' {
                                $extra = Join-Path $testDir 'unexpected.txt'
                                Set-Content -LiteralPath $extra -Value 'Regression fixture'
                                $manifest.files = @($manifest.files) + @([pscustomobject]@{path='unexpected.txt'; sha256=(Get-Sha $extra)})
                            }
                            'MissingPayload' {
                                $relative = 'licenses/dotnet-runtime/LICENSE.TXT'
                                Remove-Item -LiteralPath (Join-Path $testDir $relative) -Force
                                $manifest.files = @($manifest.files | Where-Object path -ne $relative)
                            }
                            default { throw "Unknown action: $($case.Action)" }
                        }
                        $manifest | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $manifestPath -Encoding utf8
                    }
                }
            }
            $timer = [Diagnostics.Stopwatch]::StartNew()
            if ($case.Action -eq 'ExistingOutput') {
                # Exercise the real packager in an isolated repository-shaped fixture.
                New-Item -ItemType Directory -Path $testDir | Out-Null
                $fixtureTools = Join-Path $testDir 'tools'
                $fixturePublish = Join-Path $testDir "publish/$Runtime"
                $fixtureDist = Join-Path $testDir 'artifacts/distribution'
                foreach ($dir in @($fixtureTools,$fixturePublish,$fixtureDist)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
                Copy-Item -LiteralPath $validator,$packager -Destination $fixtureTools
                Copy-Item -LiteralPath (Join-Path $root 'LICENSE'),(Join-Path $root 'README.md'),(Join-Path $root 'CHANGELOG.md') -Destination $testDir
                Get-ChildItem -LiteralPath $published -Force | Copy-Item -Destination $fixturePublish -Recurse -Force
                Copy-Item -LiteralPath $archive,$checksum -Destination $fixtureDist
                $fixtureArchive = Join-Path $fixtureDist ([IO.Path]::GetFileName($archive))
                $fixtureChecksum = "$fixtureArchive.sha256"
                $result = Invoke-Child (Join-Path $fixtureTools 'New-DistributionPackage.ps1') @('-Runtime',$Runtime)
                $unchanged = ((Get-Sha $fixtureArchive) -eq $archiveBefore) -and ((Get-Sha $fixtureChecksum) -eq $checksumBefore)
            } else {
                $result = Invoke-Child $validator @('-Directory',$testDir,'-Runtime',$Runtime,'-Extracted')
                $unchanged = $true
            }
            $timer.Stop()
            $matched = $result.Output -match $case.Expected
            $passed = ($result.ExitCode -eq 1) -and $matched -and $unchanged
            Write-Host "`n$($case.Id): $($case.Name)"
            Write-Host $result.Output
            [pscustomobject]@{Id=$case.Id; Scenario=$case.Name; ExitCode=$result.ExitCode; ReasonMatched=$matched; Passed=$passed; Skipped=$false; Seconds=[math]::Round($timer.Elapsed.TotalSeconds,3)}
        } finally {
            if (Test-Path -LiteralPath $testDir) { Remove-Item -LiteralPath $testDir -Recurse -Force }
        }
    }
    $results | Format-Table -AutoSize
    $passedCount = @($results | Where-Object Passed).Count
    $skippedCount = @($results | Where-Object Skipped).Count
    $executedCount = $cases.Count - $skippedCount
    $originalUnchanged = ((Get-Sha $archive) -eq $archiveBefore) -and ((Get-Sha $checksum) -eq $checksumBefore)
    [pscustomobject]@{Total=$cases.Count; Passed=$passedCount; Skipped=$skippedCount; Failed=($executedCount-$passedCount); SuccessRate=('{0:P2}' -f ($passedCount/$executedCount)); OriginalUnchanged=$originalUnchanged} | Format-List
    if ($passedCount -ne $executedCount -or !$originalUnchanged) { throw 'Distribution rejection regression failed.' }
    Write-Host 'Distribution rejection regression passed.'
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
