# JSON output contract — schemaVersion 1

Invoke `git-snitch --format json --commits -- sample.cs`. Example (illustrative commit hash):

```json
{
  "schemaVersion": 1,
  "file": "sample.cs",
  "totalLines": 1,
  "totalAuthors": 1,
  "groups": [
    {
      "author": "Alice",
      "lineCount": 1,
      "lines": [
        {"lineNumber": 1, "code": "hello", "commit": "0123456789abcdef0123456789abcdef01234567"}
      ]
    }
  ]
}
```

| Field | Type | Meaning |
|---|---|---|
| `schemaVersion` | integer | Always 1 in this implementation |
| `file` | string | Original CLI path argument |
| `totalLines` | integer | Sum of included group line counts |
| `totalAuthors` | integer | Number of included groups |
| `groups` | array | Ordered author groups |
| `groups[].author` | string | First encountered spelling of case-insensitively grouped author |
| `groups[].lineCount` | integer | Number of lines in group |
| `groups[].lines` | array | Ascending source line numbers |
| `groups[].lines[].lineNumber` | integer | Positive, one-based source line number |
| `groups[].lines[].code` | string | Source line without its line terminator; may be empty |
| `groups[].lines[].commit` | string, optional | Full Git identifier, emitted with `--commits` |

The parser accepts 40- or 64-character hexadecimal identifiers, including all-zero identifiers for uncommitted lines. Without `--commits`, the property is omitted, not null. Counts reflect filtering; filtered line numbers need not be contiguous. No author field is repeated inside each line. An empty result has zero counts and `groups: []`.

The actual formatter emits compact JSON followed by a writer newline. JSON escaping may represent Unicode with escape sequences; decode with a JSON parser. Consumers should check exit status, validate schemaVersion, and avoid depending on object property order. A nonzero exit may leave partial output. Help is text even though analysis supports JSON.

PowerShell example:

```powershell
$raw = git-snitch --format json --commits -- sample.cs
if ($LASTEXITCODE -ne 0) { throw 'Git Snitch failed' }
$result = $raw | ConvertFrom-Json
if ($result.schemaVersion -ne 1) { throw 'Unsupported schema' }
$result.groups | Select-Object author, lineCount
```
