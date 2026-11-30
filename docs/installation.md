# Installation and configuration

## Prerequisites

- Git on PATH (`git --version`).
- .NET 8 SDK for source builds (`dotnet --list-sdks`). Framework-dependent builds also need the .NET 8 runtime.
- For extension development, Node.js/npm compatible with the locked dependencies and VS Code matching the manifest engine `^1.146.0`.

From the repository root:

```powershell
dotnet restore GitSnitch/GitSnitch.csproj
dotnet build GitSnitch/GitSnitch.csproj -c Release -warnaserror
dotnet GitSnitch/bin/Release/net8.0/git-snitch.dll --help
```

## Publish locally

See [automated publishing](publishing.md) and the [compatibility matrix](compatibility.md).

Example for Windows x64 (a proposed publish command, not a verified release):

```powershell
dotnet publish GitSnitch/GitSnitch.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:PublishTrimmed=false -o publish/win-x64
.\publish\win-x64\git-snitch.exe --help
```

For Linux/macOS use the appropriate RID (`linux-x64`, `linux-arm64`, `osx-x64`, `osx-arm64`); Windows ARM64 uses `win-arm64`. Run the resulting `git-snitch` executable on the target OS. Git remains an external prerequisite even for self-contained builds. These targets require R16-12 smoke testing; publishing may require runtime-pack downloads.

Add the publish directory (not the executable) to your user PATH to invoke `git-snitch` directly. Git also discovers `git-snitch` on PATH as `git snitch`. For a temporary Windows PowerShell session:

```powershell
$env:Path = "$(Resolve-Path publish/win-x64);$env:Path"
git-snitch --help
git snitch --help
```

## VS Code

From `git-snitch-extension`, run `npm ci`, `npm run compile`, and optionally `npm test`. Use the extension development host or package with `npx @vscode/vsce package` and install the resulting VSIX. Packaging is not yet verified for this revision.

| Setting | Default | Meaning |
|---|---|---|
| `gitSnitch.executablePath` | empty | Use CLI on PATH, or specify executable path |
| `gitSnitch.author` | empty | Author substring filter |
| `gitSnitch.sort` | `name` | `name` or `lines` |
| `gitSnitch.commits` | false | Include commit suffixes |
| `gitSnitch.ignoreWhitespace` | false | Pass whitespace-ignore flag |
| `gitSnitch.timeoutSeconds` | 45 | Extension timeout, 1–600 seconds |

Right-click a local file and choose **Git Snitch: Analyze File**. Results appear beside the source editor. The extension currently uses text output; the output channel may also show analysis output and diagnostics. Its timeout is separate from the CLI's internal 30-second Git deadline.

Never put the cancellation probe's test executable named `git`/`git.exe` on permanent PATH.
