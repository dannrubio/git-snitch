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
| [Revision history](CHANGELOG.md) | Changes and verification status |
| [Revision 16](REVISION-16.md) | Requirement tracking and known follow-ups |

## Current verification

Revision 16.2.1: 83 xUnit cases passed on Windows, followed by ten successful suite and cancellation-probe iterations, as reported by the project owner. Revision 16.3 changes documentation only (including one test-helper comment). Linux/macOS and published-binary verification are pending R16-12. No release binaries are included here.

The [VS Code extension](git-snitch-extension/README.md) currently consumes text output, not JSON. Its manifest declares MIT; the archive contains no root LICENSE file, so repository-wide licensing should be clarified before distribution.
