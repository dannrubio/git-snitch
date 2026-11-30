# Revision 16 — Core refactoring (R16-01 through R16-07)

Default text output remains unchanged; use `--format json` for schemaVersion 1 JSON. `--commits` includes full commit identifiers in JSON and retains abbreviated identifiers in text. JSON source lines inherit their author from the containing group. Counts reflect filtered results. Errors remain on stderr.

GitBlameService, BlameLine, project dependencies and the VS Code extension are unchanged. Explicit console UTF-8 and comprehensive cancellation hardening are deferred. JSON is serialized in memory before writing; large-output behavior needs further verification.

Run `dotnet build GitSnitch.Tests/GitSnitch.Tests.csproj -c Release -warnaserror` and `dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --no-build`. Ten new test cases supplement the existing 39. Build and tests have not been executed in the preparation environment (no .NET SDK).

## Revision 16.1 — R16-08 and R16-09

Console output is explicitly UTF-8 without BOM; Git blame requests UTF-8 metadata and redirected streams use UTF-8. Analysis checks cancellation during grouping and before/after sorting. Text checks cancellation around each write. JSON generation checks each group and line, buffering the complete document before writing. Cancellation during the final output write can still leave partial output; consumers must check the exit code. Individual sorts, string encoding and OS writes are not guaranteed to be interruptible. JSON remains buffered in memory. Seven new test cases cover Unicode and deterministic cancellation; expected total 56. Test restructuring and SortOrder changes are deferred. No SDK is available in the preparation environment; build and test verification is required locally.

## R16-10 — test expansion

Migrated all 16 cases from Revision16Tests.cs and EncodingCancellationTests.cs into component-oriented classes. Added 20 cases (76 expected total), including parser validation, deterministic ordering, empty output, cancellation during final JSON writing, 10,000-line JSON completeness, Unicode paths, CLI errors and text/JSON consistency. Production code and extension unchanged.

Pending: compile and execute on .NET 8; byte-level BOM test, real CLI Ctrl+C exit-code test, and repeated stability runs. The large-result test is a correctness regression, not a performance benchmark.
