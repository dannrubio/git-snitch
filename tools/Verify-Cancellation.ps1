param([string]$Executable)

$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
$project = Join-Path $PSScriptRoot 'CancellationProbe/CancellationProbe.csproj'

dotnet build $project -c Release

if ($LASTEXITCODE -ne 0) {
    throw 'Probe build failed.'
}

$cli = if ($Executable) { (Resolve-Path -LiteralPath $Executable).Path } else { Join-Path $root 'GitSnitch/bin/Release/net8.0/git-snitch.dll' }

if (!(Test-Path $cli)) {
    throw 'Build GitSnitch in Release first.'
}

$probe = Join-Path $PSScriptRoot 'CancellationProbe/bin/Release/net8.0/git.exe'

if ($env:OS -ne 'Windows_NT') {
    & (Join-Path $PSScriptRoot 'CancellationProbe/bin/Release/net8.0/git') verify $cli

    if ($LASTEXITCODE -ne 0) {
        throw 'Cancellation verification failed.'
    }

    return
}

# Never use -NoNewWindow:
# CTRL_C_EVENT must not reach the calling shell.

$out = [IO.Path]::GetTempFileName()
$err = [IO.Path]::GetTempFileName()
$p = $null

try {
    $p = Start-Process -FilePath $probe `
        -ArgumentList @('verify', ('"' + $cli + '"')) `
        -RedirectStandardOutput $out `
        -RedirectStandardError $err `
        -PassThru

    # Retain the native process handle before termination.
    $null = $p.Handle

    if (!$p.WaitForExit(45000)) {
        throw 'Probe exceeded deadline; inspect the isolated console.'
    }

    $p.WaitForExit()
    $p.Refresh()

    Get-Content $out
    Get-Content $err

    $exitCode = $p.ExitCode

    if ($null -eq $exitCode) {
        throw 'Unable to retrieve cancellation probe exit code.'
    }

    if ($exitCode -ne 0) {
        throw "Cancellation probe failed: $exitCode"
    }

    Write-Host 'Cancellation probe passed all checks.' -ForegroundColor Green
}
finally {
    if ($null -ne $p) {
        $p.Dispose()
    }

    Remove-Item $out, $err -ErrorAction SilentlyContinue
}

exit 0
