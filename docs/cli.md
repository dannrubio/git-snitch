# CLI reference

```text
 git-snitch [options] <file>
```

| Argument | Behavior |
|---|---|
| `--author NAME` | Case-insensitive ordinal substring match against author name |
| `--sort name` | Default: case-insensitive ordinal author order |
| `--sort lines` | Descending attributed line count, ties by author name |
| `--format text` | Default human-readable output |
| `--format json` | Version 1 JSON document |
| `--commits` | Eight-character commit prefix in text; full identifier in JSON |
| `-w`, `--ignore-whitespace` | Pass `-w` to Git blame |
| `--` | End options; exactly one file must follow, with no earlier file argument |
| `-h`, `--help` | Help when used alone; no arguments also shows help |

Option names and sort/format values are case-sensitive. Repeated author/sort/format options use the last valid value. Missing values, unknown options, extra files and blank paths fail. Quote paths with spaces. Relative paths resolve from the caller's directory; absolute paths also work from outside the repository. The original path argument is retained in output.

```powershell
git-snitch --author "Alice" --sort lines --commits -- "src/my file.cs"
git-snitch --format json -- src/example.cs
```

## Text output

Illustrative output with `--commits`:

```text
Git Snitch: sample.cs

Author: Alice (1 lines)
-------------------------------------------------------
    1 | hello [01234567]
```

The header is followed by author sections, a 55-hyphen separator and lines with a right-aligned minimum five-character line number, ` | `, original source text and optional commit suffix. Lines within a group are ascending by source line number. Empty results display `No attributable lines found.` or `No lines found for author: NAME`. Group headers include a literal LF before `Author:`; writer line endings otherwise depend on the platform. Text is a presentation format, not an unambiguous machine protocol (source text can resemble a commit suffix).

## Exit status and diagnostics

| Code | Meaning |
|---|---|
| 0 | Successful analysis (including empty results) or help |
| 1 | Handled argument, Git, I/O, timeout or cancellation failure |

Handled errors are written to stderr with `git-snitch: ` prefix. Ctrl+C during analysis requests cancellation and reports `Operation cancelled.`. Unexpected runtime failures are not guaranteed to use code 1. Successful analysis writes UTF-8 without BOM to stdout. A failure during output can leave partial stdout; discard it if exit status is nonzero.

For missing executable errors check Git on PATH; for blame errors check the path, repository and tracked history. For output-limit or timeout errors see [architecture](architecture.md). No CLI timeout or output-limit override is currently exposed.
