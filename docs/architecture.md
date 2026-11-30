# Architecture and processing lifecycle

```mermaid
flowchart TD
    A[Program: parse arguments] --> B[GitBlameService: execute Git]
    B --> C[Parse porcelain into BlameLine records]
    C --> D[BlameAnalysisService: filter, group, sort]
    D --> E{Output format}
    E --> F[TextOutputFormatter]
    E --> G[JsonOutputFormatter]
    F --> H[stdout]
    G --> H
```

| Component | Responsibility |
|---|---|
| `Program.cs` | UTF-8 console configuration, orchestration, Ctrl+C handler, error reporting |
| `CommandLine/` | Parse and validate arguments; immutable options record and output enum |
| `GitBlameService.cs` | Resolve path, execute Git, bound output, parse porcelain, cleanup |
| `Models/` | BlameLine, AuthorGroup and AnalysisResult records |
| `Services/BlameAnalysisService.cs` | Case-insensitive filtering/grouping, deterministic sorting |
| `Formatters/` | Async text/JSON writers behind IOutputFormatter |
| `git-snitch-extension/` | Run CLI, parse text, display results and navigation |
| `GitSnitch.Tests/`, `tools/` | Regression suite and isolated signal probe |

## Git execution

The service resolves the full file path and sets Git's working directory to its parent. It launches `git blame --line-porcelain --encoding=UTF-8 [-w] -- <basename>` with an argument list, not shell interpolation. Both redirected streams are read concurrently as UTF-8. Nonzero Git status becomes a handled error. The parser checks record headers, required metadata and line-number consistency before producing source records. Attribution reflects Git blame's last attributed author, not necessarily the original author.

## Limits and cancellation

| Limit | Value |
|---|---|
| Git execution/parsing deadline | 30 seconds by default (service API accepts override) |
| Git stdout | 16,777,216 decoded characters |
| Git stderr | 65,536 decoded characters |
| Cleanup observation deadline | 5 seconds |
| Extension timeout | 45 seconds by default |

The Git deadline does not bound the entire CLI pipeline. Ctrl+C sets a shared cancellation token; Git execution links that token with its own deadline. A timeout is reported separately from user cancellation. Failure cleanup attempts to kill the running process tree and observes outstanding tasks. Cleanup is best effort; descendants may survive if the parent has already exited.

Analysis checks cancellation during grouping and around sorts. Text checks around each write; JSON checks during generation and before/after its final write. Sorting, encoding and OS writes are not necessarily interruptible. JSON buffers bytes and then a string, so memory use scales with output. Partial stdout is possible on cancellation during writing. The extension uses its own process timeout and cancellation behavior; it does not consume JSON yet.

## Known follow-ups

R16-12: target publishing and compatibility tests, including Linux/macOS signal delivery. Revision 17: process-tree cleanup when parent exits, probe launcher timeout cleanup and independent cleanup exception handling; review Git environment and output limits. Revision 18: JSON extension integration and results/output-channel improvements. Revision 19: CI/CD and distribution. These are planned, not implemented guarantees.
