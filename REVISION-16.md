# Revision 16 — core refactoring and verification

## Requirements

| ID | Scope | Status |
|---|---|---|
| R16-01 | CLI parser | Implemented |
| R16-02 | CLI options | Implemented |
| R16-03 | Analysis models | Implemented |
| R16-04 | Analysis service | Implemented |
| R16-05 | Text formatter | Implemented |
| R16-06 | JSON formatter | Implemented |
| R16-07 | Program orchestration | Implemented |
| R16-08 | UTF-8 encoding | Implemented and Windows-tested |
| R16-09 | Cancellation hardening | Implemented and Windows-tested |
| R16-10 | Automated testing | Closed in Windows scope |
| R16-11 | Technical documentation | Revision 16.3 delivered for review |
| R16-12 | Compatibility and publishing | Pending |

## Implementation history

Revision 16 separated parsing, analysis and output. Default text remains compatible; JSON schemaVersion 1 uses filtered counts and full optional commit IDs. Revision 16.1 explicitly sets UTF-8 without BOM, requests UTF-8 Git metadata and adds cooperative cancellation. JSON remains buffered. Revision 16.2 migrated 16 cases and added 20 (76 total). Revision 16.2.1 added seven xUnit cases and a standalone cancellation probe (83 xUnit cases plus three checks). See [changelog](CHANGELOG.md).

## R16-10 closure

| ID | Coverage | Status |
|---|---|---|
| 01 | Redistribute revision tests | Complete |
| 02 | Redistribute encoding/cancellation tests | Complete |
| 03 | CLI argument validation | Complete |
| 04 | Analysis service | Complete |
| 05 | Text formatter | Complete |
| 06 | JSON formatter | Complete |
| 07 | Unicode paths | Complete |
| 08 | Raw-byte UTF-8 BOM | Complete |
| 09 | Final output cancellation | Complete |
| 10 | CLI signal, stderr, exit and child cleanup | Windows verified |
| 11 | Text/JSON consistency | Complete |
| 12 | Real Git large-file regression | Complete |
| 13 | Error handling | Complete |
| 14 | Repeated stability | Windows verified |

## Verification record — 2026-11-30

Project owner reported 83/83 xUnit tests passing and all three cancellation checks true. The original Windows launcher reported a blank exit code despite passing probe checks; retaining `$p.Handle`, waiting, refreshing and explicitly checking null resolved the observed failure. The corrected launcher returned 0.

Ten subsequent iterations reported successful exit codes for both suite and probe:

| Run | xUnit seconds | Probe seconds |
|---:|---:|---:|
| 1 | 15.701 | 2.546 |
| 2 | 17.558 | 2.301 |
| 3 | 16.180 | 2.439 |
| 4 | 16.528 | 2.160 |
| 5 | 16.196 | 2.133 |
| 6 | 16.418 | 2.182 |
| 7 | 16.119 | 2.265 |
| 8 | 17.389 | 2.303 |
| 9 | 16.309 | 2.186 |
| 10 | 16.953 | 2.232 |
| Mean | 16.5351 | 2.2747 |
| Total | 165.351 | 22.747 |

Combined measured duration: 188.098 seconds. Assuming all 83 cases were discovered each time, 830 xUnit executions plus 30 probe checks succeeded. Quiet-loop exit codes do not independently establish discovery counts. Prior 76-case mean was 14.3266 seconds; the new mean is about 15.42% higher. Probe timing includes build overhead. These are local regression timings, not production performance or leak benchmarks.

## R16-11 deliverables

Root README; [installation/configuration](docs/installation.md); [CLI and text specification](docs/cli.md); [JSON contract](docs/json-schema.md); [architecture, lifecycle, errors and limits](docs/architecture.md); [testing guide](GitSnitch.Tests/README.md); [changelog](CHANGELOG.md); this reconciled revision record; corrected author comment. No application logic changes.

## Outstanding work

R16-12: Windows/Linux/macOS publish and smoke tests, including Unix cancellation verification. Revision 17: launcher timeout currently throws without explicitly killing the probe (R7-01); probe cleanup operations can prevent later cleanup if an earlier operation throws (R7-02); production process-tree cleanup after parent exit remains a concern. JSON buffering and non-interruptible operations remain documented limitations. Root license clarification is recommended before distribution.

Revision 16.3 was prepared without a .NET SDK; no new runtime test result is claimed. Re-run the suite and probe before committing the documentation revision.
