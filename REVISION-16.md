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
| R16-11 | Technical documentation | Completed and accepted |
| R16-12 | Compatibility and publishing | R16.4.3 Windows acceptance passed; six manifests validated; public-release checks pending |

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

R16-12: remaining five native smoke/cancellation and archive checks, NEG-21 on a case-sensitive filesystem, and licensing acceptance. Revision 17: launcher timeout currently throws without explicitly killing the probe (R7-01); probe cleanup operations can prevent later cleanup if an earlier operation throws (R7-02); production process-tree cleanup after parent exit remains a concern. JSON buffering and non-interruptible operations remain documented limitations. Root MIT license approved and corrected.

Revision 16.3 was accepted after the owner reported ten successful suite/probe iterations on Windows. Mean suite 26.7775 s, probe 4.3123 s; totals 267.775 s and 43.123 s (combined 310.898 s). Suite range 15.149–41.483 s; probe range 2.153–11.040 s. The timing anomaly has no confirmed cause; executable logic was unchanged. Retain the earlier 16.5351 s suite mean as provisional reference. Quiet-loop discovery counts are not independently confirmed.

## R16-12 delivery

See [publishing](docs/publishing.md) and [compatibility](docs/compatibility.md). Six-target publishing, smoke tests, packaging and published-executable cancellation support are implemented but not runtime-tested in the preparation environment. Root MIT license approved and corrected. Windows acceptance is recorded below; public-release acceptance remains open.

## Revision 16.4 / 16.4.1

Owner reported 83/83 tests and ten successful iterations of four procedures (40/40). Mean seconds: xUnit 14.4596, DLL cancellation 2.2792, published smoke 2.4102, published cancellation 2.3500; combined 21.4989. Extracted Windows x64 executable hash matched and help, smoke and cancellation passed. R16.4-F01 fixed Git subcommand smoke invocation; F03 corrected root MIT license. F02 corrected for all six published directories in R16.4.2; other five archives pending. Other five native targets pending. No public release approval.

Revision 16.4.1 implemented capture, collection and validation tooling; subsequent verification is recorded below. No production C# or existing regression test changes.


## Revision 16.4.2 verification — 2026-11-30

Owner reported clean Release (1.0 s), non-incremental warnings-as-errors build (3.9 s), 83/83 xUnit cases (20.2 s), 18/18 distribution rejections with matching diagnostics and unchanged original archive/checksum. All six publications and independent manifest checks returned 0. Twelve pack records reported 8.0.34: ten resolved-pack sources and two Windows host NuGet fallbacks. DLL and published Windows x64 cancellation each passed three assertions; native smoke and post-execution manifest validation passed. R16.4.1-F02 closed in tested scope. These are owner-reported results, not independent execution or authenticity verification.

## Revision 16.4.3 corrective scope

| Finding | Disposition |
|---|---|
| F01 README status | Documentation corrected |
| F02 revision records | Documentation corrected |
| F03 publishing/compatibility | Documentation corrected |
| F04 case-sensitive filesystem gap | Ordinal membership and exact allowlists implemented; NEG-19/20 passed on Windows; NEG-21 pending |
| F05 localized diagnostics | Deferred to R17 |
| F06 concurrent packaging race | Deferred to R17; serialize packaging per RID |

NEG-19 and NEG-20 cover case-renamed required files; NEG-21 covers an additional case-variant executable on a case-sensitive fixture filesystem. Updated suite execution passed on Windows as recorded below. Source merge remains subject to staged review and owner approval of the outstanding public-release gates. Public release additionally requires remaining native and archive checks and licensing acceptance. No C# or extension changes in this corrective revision.

## Revision 16.4.3 final verification — 2026-11-30

Owner-reported results: CLI Release build 5.6 s; test project Release build 3.1 s (both non-incremental, warnings as errors); 83/83 xUnit cases, zero failed or skipped, 19.5 s test duration (19.9 s command). Both updated PowerShell scripts parsed without errors. Two rejection runs each passed 20 applicable cases with matching diagnostics, one expected NEG-21 skip, zero failures, exit 0 and original archive/checksum unchanged. All six published directories passed manifest validation.

The regenerated Windows x64 archive (30,622,305 bytes) passed checksum verification, extracted manifest validation, native smoke and all three cancellation assertions. Recorded archive SHA-256: `7DCE8FEDEF6789B88A31C4FB44D0CE276074D8FF54C01A2F39F91CFC9BCE5371`. Published and extracted executable SHA-256 both matched `B73B5CEC865AAFCF63611D9DC32CFFFB4E5E77E466087FBCB26D978CA82F1B5B`. This archive hash identifies the tested snapshot before this documentation-only closure; repackaging changed documentation will change the archive hash.

Windows functional acceptance passed. NEG-21, the other five native smoke/cancellation and archive checks, and licensing acceptance remain public-release gates. Source merge is subject to owner approval of this separation and staged review. Results are owner-reported, not independent runtime or authenticity verification.
