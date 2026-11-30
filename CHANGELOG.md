# Changelog

## Revision 16.4.3 — ordinal filesystem validation

- Use ordinal manifest path membership and case-sensitive filesystem allowlists; preserve literal backslashes on Unix.
- Add NEG-19 through NEG-21 for case-variant paths; skip NEG-21 only on case-insensitive fixture filesystems.
- Reconcile verification records. Owner reported successful warnings-as-errors Release builds, 83/83 xUnit tests, two 20-pass/1-skip rejection runs, six manifest validations and regenerated Windows x64 archive checksum, extracted smoke and cancellation checks on 2026-11-30. NEG-21 remains pending on a case-sensitive filesystem; public release remains on hold.
- Defer localized diagnostics and concurrent packaging ownership to Revision 17.

## Revision 16.4.2 — distribution regression

- Reject manifest payloads outside the exact required allowlist (R16.4.1-F02).
- Add automated 18-case rejection suite with diagnostic and archive integrity checks.
- Owner reported 18/18 rejection tests, 83/83 xUnit tests, six validated publications and Windows x64 smoke/cancellation success.

## Revision 16.4.1 — distribution licensing

- Capture runtime asset and single-file host provenance during publish.
- Collect matching runtime and host notices; validate manifest hashes before packaging.
- Correct verification records; subsequent tooling execution is recorded in later revisions. Public release remains pending.

## Revision 16.4 — publishing tooling

- Add six-RID publish script, published executable smoke checks, distribution packaging and SHA-256 checksums.
- Extend cancellation probe to accept a published executable while preserving DLL mode.
- Record native verification matrix; root MIT license approved and Windows x64 functional checks passed; redistribution acceptance pending.

## Revision 16.3 — documentation

- Add root README, installation, CLI, JSON contract and architecture guides.
- Update test instructions, verification record and requirement tracking.
- Correct test-helper author comment. No executable logic or dependency changes.
- Record outstanding cross-platform and cleanup work.
- Owner reported ten successful Windows suite/probe iterations (means 26.7775 s and 4.3123 s; cause of timing variation unverified).

## Revision 16.2.1 — regression completion

- Add two raw UTF-8 tests and five 10,000-line real Git regression tests.
- Add isolated cancellation probe with three acceptance checks; fix Windows launcher exit-code retrieval by retaining the process handle.
- Project owner reports 83 xUnit tests passing and ten successful suite/probe iterations on Windows (2026-11-30).

## Revision 16.2 — test expansion

- Migrate 16 revision-specific cases to component-oriented classes; add 20 cases (76 total).
- Expand parser, formatter, Unicode, ordering and error coverage.

## Revision 16.1 — encoding and cancellation

- Explicit UTF-8 output without BOM, UTF-8 Git metadata and cooperative cancellation throughout analysis and formatting.
- Seven additional tests (56 total).

## Revision 16 — core refactoring

- Separate argument parsing, models, analysis and formatters; add schemaVersion 1 JSON.
- Preserve default text output; ten additional tests (49 total).

## Earlier baseline

Revision 13: 39 CLI/service tests. Revision 15: side-by-side VS Code results view. See repository history for individual commits.
