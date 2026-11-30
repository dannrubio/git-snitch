# Git Snitch

A .NET 8 command-line utility that groups Git blame source lines by their last attributed author, with an optional VS Code extension. Attribution is not proof of ownership or original authorship; Git history, whitespace settings and uncommitted changes affect results.

## Quick start

Install the .NET 8 SDK and Git, available on PATH. From the repository root:

```powershell
dotnet run --project GitSnitch -c Release -- --help
dotnet run --project GitSnitch -c Release -- --sort lines --commits -- GitSnitch/Program.cs
dotnet run --project GitSnitch -c Release -- --format json -- GitSnitch/Program.cs
```

Analyze one Git-tracked file at a time. Text is the default; JSON is intended for programmatic consumers. Check the exit code before consuming output.

## Documentation

| Guide | Contents |
|---|---|
| [Installation](docs/installation.md) | Build, publish, PATH and extension configuration |
| [CLI reference](docs/cli.md) | Arguments, text output and errors |
| [JSON contract](docs/json-schema.md) | Version 1 fields and examples |
| [Architecture](docs/architecture.md) | Components, lifecycle and limits |
| [Testing](GitSnitch.Tests/README.md) | Regression suite and cancellation probe |
| [Publishing](docs/publishing.md) | Multi-target builds and packaging |
| [Compatibility](docs/compatibility.md) | Native verification matrix |
| [Revision history](CHANGELOG.md) | Changes and verification status |
| [Revision 16](REVISION-16.md) | Requirement tracking and known follow-ups |

## Current verification

Revision 16.4.2 owner-reported verification (2026-11-30): 83/83 xUnit tests, 18/18 distribution rejection tests, six successful runtime publications and manifest validations, and Windows x64 DLL/published cancellation and native smoke checks. The Windows x64 extracted package also passed functional and manifest checks. All twelve pack records report .NET 8.0.34. Other native targets and archives remain pending.

Revision 16.4.3 adds ordinal filesystem path validation and case-variant regression coverage; owner-reported verification on 2026-11-30 passed both Release builds with warnings as errors, 83/83 xUnit tests, two runs of 20/20 applicable rejection tests (NEG-21 skipped each time), all six manifest validations and regenerated Windows x64 archive checksum, extracted smoke and cancellation checks. NEG-21 on a case-sensitive filesystem remains pending. With an existing validated publication and archive, run:

```powershell
pwsh -NoProfile -File tools/Test-DistributionRejections.ps1 -Runtime win-x64
```

See [publishing](docs/publishing.md) for prerequisites and conditional test skips. No release binaries are included here; public release remains on hold.

The [VS Code extension](git-snitch-extension/README.md) currently consumes text output, not JSON. Its manifest declares MIT; the repository-wide MIT license is present.

## License

Git Snitch is licensed under the [MIT License](LICENSE).

Copyright (c) 2026 dannrubio.
