# Git Snitch .NET 8 tests

Run from the repository root:

```powershell
dotnet restore GitSnitch.Tests/GitSnitch.Tests.csproj
dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --verbosity normal
```

Requirements: .NET 8 SDK and Git on PATH. The integration tests create temporary Git repositories, configure repository-local author details, and delete their temporary files afterward. CLI tests invoke `dotnet` with the built GitSnitch assembly. No network access is required after NuGet packages have been restored.

Cancellation and timeout coverage includes deterministic tests that start a blocking
child process, confirm its PID, request cancellation or await the deadline, and
verify that the child process has terminated. These replace the skipped,
timing-sensitive 60,000-line stress test. The production API still starts Git;
tests use an internal process factory seam to substitute a blocking OS process.

The test process helper waits for terminated child processes and observes redirected stream readers before deleting temporary repositories. CLI and service integration tests also exercise absolute paths from outside the temporary repository.

The production service now resolves absolute file paths using the file's parent directory as the Git working directory, so calls made outside the repository can succeed. Relative paths retain the caller's working directory.

## November 2026 test hardening

- Test repositories suppress system/global Git configuration and inherited Git author/committer identities.
- Commit fixtures use explicit `--author` values.
- Test process stdout/stderr are bounded (4 MiB / 256 KiB).
- Repository creation preserves its original failure if cleanup also fails.
- CLI tests verify case-insensitive author filtering, actual sorting order, and runtime configuration availability.

**Verification:** Run the suite on Windows and in CI. The blocking-process
lifecycle tests require `cmd.exe` on Windows or `/bin/sh` and `sleep` on Unix.
They validate the process termination and cancellation paths without relying
on Git execution speed.

## Revision 16.2.1 verification (current suite)

83 xUnit cases include parser, service, formatter, Unicode, raw-byte BOM, real Git and CLI tests. Five large-file cases use 10,000 unique lines across three commits; these are correctness tests, not performance benchmarks. The standalone probe is separate from xUnit and contributes three checks, not three discovered tests.

```powershell
dotnet clean GitSnitch.Tests/GitSnitch.Tests.csproj -c Release
dotnet build GitSnitch.Tests/GitSnitch.Tests.csproj -c Release -warnaserror --no-incremental
# Stop if the build fails.
dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --no-build --verbosity normal
powershell -NoProfile -File .\tools\Verify-Cancellation.ps1
```

Expected: 83 passed, zero failed/skipped; probe prints `{"ExitCodeIsOne":true,"CancellationReported":true,"GitProcessExited":true}` and exits 0. On Linux/macOS use `pwsh -NoProfile -File ./tools/Verify-Cancellation.ps1`; runtime verification is pending. Review downloaded scripts before using `Unblock-File` if needed. Never run the Windows probe directly in a shared console or use `-NoNewWindow`; never add the controlled Git substitute to permanent PATH.

The launcher retains the process handle before waiting, refreshes process state, and checks for a missing exit code explicitly. Its 45-second timeout cleanup and the probe's sequential cleanup are deferred reliability findings.

### Repeat stability verification (Windows PowerShell)

```powershell
$results = foreach ($i in 1..10) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --no-build --verbosity quiet | Out-Host
    $testCode = $LASTEXITCODE
    $timer.Stop()
    $testSeconds = $timer.Elapsed.TotalSeconds
    if ($testCode -ne 0) { throw "Test iteration $i failed" }
    $timer.Restart()
    powershell -NoProfile -File .\tools\Verify-Cancellation.ps1 | Out-Host
    $probeCode = $LASTEXITCODE
    $timer.Stop()
    if ($probeCode -ne 0) { throw "Probe iteration $i failed" }
    [pscustomobject]@{ Iteration=$i; TestSeconds=$testSeconds; ProbeSeconds=$timer.Elapsed.TotalSeconds }
}
$results | Format-Table
$results | Measure-Object TestSeconds -Average -Minimum -Maximum -Sum
$results | Measure-Object ProbeSeconds -Average -Minimum -Maximum -Sum
```

See [Revision 16 verification record](../REVISION-16.md) for the reported Windows results. Confirm test discovery counts separately; exit codes alone do not establish how many tests ran.
