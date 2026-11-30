[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Directory,

    [Parameter(Mandatory)]
    [ValidateSet(
        'win-x64',
        'win-arm64',
        'linux-x64',
        'linux-arm64',
        'osx-x64',
        'osx-arm64'
    )]
    [string]$Runtime,

    [switch]$Extracted
)

$ErrorActionPreference = 'Stop'

$Directory = (Resolve-Path -LiteralPath $Directory).Path

# Load and validate the publication manifest.
$manifest = Get-Content `
    -LiteralPath (Join-Path $Directory 'publish-manifest.json') `
    -Raw | ConvertFrom-Json

if (
    $manifest.schemaVersion -ne 1 -or
    $manifest.runtime -cne $Runtime
) {
    throw 'Manifest schema or RID mismatch.'
}

# Determine the expected executable name.
$name = if ($Runtime.StartsWith('win-')) {
    'git-snitch.exe'
}
else {
    'git-snitch'
}

# Define the required manifest payload.
$required = @($name)

# Validate runtime and application host provenance.
foreach ($role in @('runtime', 'apphost')) {

    $pack = @(
        $manifest.packs |
            Where-Object role -eq $role
    )

    $expected = if ($role -eq 'runtime') {
        "Microsoft.NETCore.App.Runtime.$Runtime"
    }
    else {
        "Microsoft.NETCore.App.Host.$Runtime"
    }

    if (
        $pack.Count -ne 1 -or
        $pack[0].id -ine $expected -or
        !$pack[0].version -or
        !$pack[0].noticeSource
    ) {
        throw "Invalid $role provenance."
    }

    $required += @(
        "licenses/dotnet-$role/LICENSE.TXT"
        "licenses/dotnet-$role/THIRD-PARTY-NOTICES.TXT"
    )
}

if (@($manifest.packs).Count -ne 2) {
    throw 'Unexpected pack count.'
}

# Validate every manifest payload entry.
$seen = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::Ordinal
)

foreach ($entry in $manifest.files) {

    # Reject unsafe paths and duplicate manifest entries.
    if (
        $entry.path -notmatch '^[a-zA-Z0-9_.-]+(/[a-zA-Z0-9_.-]+)*$' -or
        ($entry.path.Split('/') | Where-Object {
            $_ -in @('.', '..')
        }) -or
        $seen.Contains($entry.path)
    ) {
        throw 'Unsafe or duplicate manifest path.'
    }

    # Revision 16.4.2 — Fix R16.4.1-F02.
    # Reject payload paths outside the required manifest allowlist.
    if ($entry.path -cnotin $required) {
        throw "Unexpected manifest entry: $($entry.path)"
    }

    # Register the validated manifest entry.
    [void]$seen.Add($entry.path)

    $file = Get-Item -LiteralPath (
        Join-Path $Directory $entry.path
    )

    # Validate file type, content, attributes and SHA-256 hash.
    if (
        $file.PSIsContainer -or
        $file.Length -eq 0 -or
        ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
        (Get-FileHash -LiteralPath $file.FullName).Hash -ine $entry.sha256
    ) {
        throw "Invalid file: $($entry.path)"
    }
}

# Ensure every required payload has a manifest entry.
foreach ($path in $required) {

    if (!$seen.Contains($path)) {
        throw "Missing manifest entry: $path"
    }
}

# Define additional permitted distribution files.
$allowed = @('publish-manifest.json')

if ($Extracted) {
    $allowed += @(
        'LICENSE'
        'README.md'
        'CHANGELOG.md'
    )
}

# Reject symbolic links, reparse points and unexpected files.
foreach ($file in Get-ChildItem `
    -LiteralPath $Directory `
    -Recurse `
    -Force
) {

    if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw 'Links are not allowed.'
    }

    if (!$file.PSIsContainer) {

        $relative = [IO.Path]::GetRelativePath(
            $Directory,
            $file.FullName
        )
        if ([IO.Path]::DirectorySeparatorChar -eq '\') {
            $relative = $relative.Replace('\', '/')
        }

        if (
            !$seen.Contains($relative) -and
            $relative -cnotin $allowed
        ) {
            throw "Unexpected file: $relative"
        }
    }
}

# Perform additional extracted distribution checks.
if ($Extracted) {

    foreach ($path in @(
        'LICENSE',
        'README.md',
        'CHANGELOG.md'
    )) {

        if (!(Test-Path `
            -LiteralPath (Join-Path $Directory $path) `
            -PathType Leaf
        )) {
            throw "Missing $path"
        }
    }

    # Compare the packaged MIT license against the repository license.
    $license = (
        Get-Content `
            -LiteralPath (Join-Path $Directory 'LICENSE') `
            -Raw
    ).Trim() -replace '\r\n', "`n"

    $expectedLicense = (
        Get-Content `
            -LiteralPath (
                Join-Path (
                    Split-Path $PSScriptRoot -Parent
                ) 'LICENSE'
            ) `
            -Raw
    ).Trim() -replace '\r\n', "`n"

    if ($license -cne $expectedLicense) {
        throw 'Extracted root license mismatch.'
    }
}

Write-Host 'Distribution contents and manifest hashes passed (not authenticity or native verification).'