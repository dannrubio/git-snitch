# Revision 16 — Core refactoring (R16-01 through R16-07)

Default text output remains unchanged; use `--format json` for schemaVersion 1 JSON. `--commits` includes full commit identifiers in JSON and retains abbreviated identifiers in text. JSON source lines inherit their author from the containing group. Counts reflect filtered results. Errors remain on stderr.

GitBlameService, BlameLine, project dependencies and the VS Code extension are unchanged. Explicit console UTF-8 and comprehensive cancellation hardening are deferred. JSON is serialized in memory before writing; large-output behavior needs further verification.

Run `dotnet build GitSnitch.Tests/GitSnitch.Tests.csproj -c Release -warnaserror` and `dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --no-build`. Ten new test cases supplement the existing 39. Build and tests have not been executed in the preparation environment (no .NET SDK).

## Revision 16.1 — R16-08 and R16-09

Console output is explicitly UTF-8 without BOM; Git blame requests UTF-8 metadata and redirected streams use UTF-8. Analysis checks cancellation during grouping and before/after sorting. Text checks cancellation around each write. JSON generation checks each group and line, buffering the complete document before writing. Cancellation during the final output write can still leave partial output; consumers must check the exit code. Individual sorts, string encoding and OS writes are not guaranteed to be interruptible. JSON remains buffered in memory. Seven new test cases cover Unicode and deterministic cancellation; expected total 56. Test restructuring and SortOrder changes are deferred. No SDK is available in the preparation environment; build and test verification is required locally.

## R16-10 — test expansion

Migrated all 16 cases from Revision16Tests.cs and EncodingCancellationTests.cs into component-oriented classes. Added 20 cases (76 expected total), including parser validation, deterministic ordering, empty output, cancellation during final JSON writing, 10,000-line JSON completeness, Unicode paths, CLI errors and text/JSON consistency. Production code and extension unchanged.

Pending: compile and execute on .NET 8; byte-level BOM test, real CLI Ctrl+C exit-code test, and repeated stability runs. The large-result test is a correctness regression, not a performance benchmark.

## Revision 16.2.1 — remaining regression coverage

- R16-10-08: two raw stdout tests use strict UTF-8 decoding and check the BOM bytes.
- R16-10-12: five real Git integration tests use 10,000 unique lines and three commits, checking attribution, text/JSON completeness, filtering and sorting.
- R16-10-10: standalone console signal probe checks exit code 1, cancellation stderr/empty stdout, and termination of a controlled Git child. On Windows it refuses to broadcast Ctrl+C unless the console contains only the probe and CLI. On Unix it sends SIGINT directly to the CLI. The probe is separate from xUnit to isolate console signals.
- Expected xUnit count: 83 (76 + 7), plus three assertions in the standalone cancellation probe. These are not 86 independently discovered xUnit cases.
- No production or extension files changed. Compilation, execution and cross-platform signal delivery remain unverified in the preparation environment.

Run the clean Release build and xUnit suite, then `powershell -NoProfile -File .\tools\Verify-Cancellation.ps1` on Windows. On Linux/macOS with PowerShell use `pwsh -NoProfile -File ./tools/Verify-Cancellation.ps1`. The probe's temporary Git substitute must never be added to permanent PATH. Run the Windows launcher from a normal shell; do not run the probe directly in a shared console.
