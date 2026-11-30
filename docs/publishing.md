# Publishing (Revision 16.4.3)

Use .NET 8 SDK, Git and PowerShell 7 (`pwsh`). Run from repository root. Runtime packs may require network access. Existing output directories are deliberately rejected to avoid stale binaries.

```powershell
pwsh -NoProfile -File tools/Publish-GitSnitch.ps1 -Runtime win-x64
pwsh -NoProfile -File tools/Test-PublishedGitSnitch.ps1 -Executable publish/win-x64/git-snitch.exe
pwsh -NoProfile -File tools/Verify-Cancellation.ps1 -Executable publish/win-x64/git-snitch.exe
```

Omit `-Runtime` to publish all six targets. Self-contained, single-file, untrimmed builds still require external Git and supported OS native dependencies. Publish success is not native execution success. On Linux/macOS use the matching RID and executable without `.exe`; ensure executable permissions (`chmod +x`) if transferring files. The cancellation probe requires the SDK and must never be installed on permanent PATH. On Windows its launcher requires a dedicated console.

## Distribution

The approved root MIT license must match its canonical text. Publish creates a manifest and runtime/host notices; missing or unexpected packs fail publishing. The Windows host fallback downloads the exact matching NuGet package over HTTPS and compares the single-file host hash. Network access may be required. Run on the target OS:

```powershell
pwsh -NoProfile -File tools/New-DistributionPackage.ps1 -Runtime win-x64
Get-FileHash artifacts/distribution/git-snitch-win-x64.zip -Algorithm SHA256
```

Windows uses ZIP; Unix targets use tar.gz on Unix to preserve executable permissions. Compare the hash to the accompanying `.sha256` file. Extract into a fresh directory and repeat smoke and cancellation tests against the extracted executable. Checksums detect corruption, not authenticity. No signing, notarization or public release is claimed. macOS security policy may require signing/notarization for distribution. Do not distribute until licensing and target-specific acceptance are complete.

## Distribution verification

Move old publish directories and archives outside the output directories before republishing. The scripts refuse existing outputs. After checking the archive SHA-256 and extracting into a fresh directory, run `pwsh -NoProfile -File tools/Test-DistributionPackage.ps1 -Directory <extracted-directory> -Runtime win-x64 -Extracted` (replace the placeholder), then repeat native smoke and cancellation checks. The manifest hashes are consistency checks, not signatures. The MSBuild capture hook and host fallback require execution testing on the installed SDK; unexpected asset metadata fails closed. The tooling is scoped to the current CoreCLR-only CLI. Additional framework or NuGet dependencies require a licensing review and tooling changes.


## Exact payload validation and rejection regression

The manifest permits only the RID executable and LICENSE.TXT / THIRD-PARTY-NOTICES.TXT for each of runtime and apphost. Filesystem membership uses ordinal case-sensitive paths; extracted archives additionally permit the root LICENSE, README.md and CHANGELOG.md. Links and unexpected files are rejected. Empty directories are not restricted by this file allowlist.

With an existing publication and matching archive/checksum, run:

```powershell
pwsh -NoProfile -File tools/Test-DistributionRejections.ps1 -Runtime win-x64
```

The suite validates baselines, mutates isolated fixtures, matches expected diagnostics and checks original archive/checksum integrity. R16.4.2 passed 18/18 on Windows x64. R16.4.3 defines 21 scenarios: NEG-19 and NEG-20 rename required files with different casing; NEG-21 adds a second case-variant executable and is skipped on case-insensitive fixture filesystems. Expect 20 passed / 1 skipped or 21 passed / 0 skipped, zero failed and exit 0. Owner-reported R16.4.3 execution on 2026-11-30 passed twice on Windows x64 (20 passed, 1 skipped, 0 failed, exit 0, original archive/checksum unchanged). All six published directories passed the updated validator. The regenerated Windows x64 archive passed checksum, extracted manifest, smoke and cancellation checks. NEG-21 remains pending on a case-sensitive filesystem. Missing-file diagnostics currently assume English PowerShell. Do not run concurrent packaging for the same RID; exclusive output ownership is deferred to R17. Package Unix targets on Unix, not Windows.
