# Revision 16 — Core refactoring (R16-01 through R16-07)

Default text output remains unchanged; use `--format json` for schemaVersion 1 JSON. `--commits` includes full commit identifiers in JSON and retains abbreviated identifiers in text. JSON source lines inherit their author from the containing group. Counts reflect filtered results. Errors remain on stderr.

GitBlameService, BlameLine, project dependencies and the VS Code extension are unchanged. Explicit console UTF-8 and comprehensive cancellation hardening are deferred. JSON is serialized in memory before writing; large-output behavior needs further verification.

Run `dotnet build GitSnitch.Tests/GitSnitch.Tests.csproj -c Release -warnaserror` and `dotnet test GitSnitch.Tests/GitSnitch.Tests.csproj -c Release --no-build`. Ten new test cases supplement the existing 39. Build and tests have not been executed in the preparation environment (no .NET SDK).

## Revision 16.1 — R16-08 and R16-09

Console output is explicitly UTF-8 without BOM; Git blame requests UTF-8 metadata and redirected streams use UTF-8. Analysis checks cancellation during grouping and before/after sorting. Text checks cancellation around each write. JSON generation checks each group and line, buffering the complete document before writing. Cancellation during the final output write can still leave partial output; consumers must check the exit code. Individual sorts, string encoding and OS writes are not guaranteed to be interruptible. JSON remains buffered in memory. Seven new test cases cover Unicode and deterministic cancellation; expected total 56. Test restructuring and SortOrder changes are deferred. No SDK is available in the preparation environment; build and test verification is required locally.
